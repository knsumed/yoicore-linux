// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! `yoi`: install, remove, update and search binary packages (C50).

use std::collections::{BTreeSet, HashMap, HashSet};
use std::fs;
use std::sync::atomic::{AtomicBool, AtomicUsize, Ordering};
use std::sync::{mpsc, Condvar, Mutex, OnceLock};
use std::io::{self, BufRead, IsTerminal, Write};
use std::os::fd::AsRawFd;
use std::os::unix::fs::MetadataExt;
use std::path::{Path, PathBuf};
use std::process::ExitCode;
use std::time::Instant;
use yoi2::atom::Atom;
use yoi2::fetch::{self, Client, Job};
use yoi2::gpkg::read_metadata;
use yoi2::index::{cp_of, main_ones, Index};
use yoi2::lists::{self, Bundle, List, Sums};
use yoi2::merge::{self, Owners};
use yoi2::resolve::{Plan, Resolver};
use yoi2::scripts::Scripts;
use yoi2::vdb::{self, Installed};
use yoi2::verify::{verify_gpkg, Keyring};
use yoi2::snapshot::{self, Store};
use yoi2::world::Unfinished;
use yoi2::{bar, kernels, moves, resolve, say, world};

const USAGE: &str = "usage: yoi [options] <command> [names...]

commands:
  update            download the package list, then update every package
  install NAME...   install packages and what they need (@set: a whole set)
  remove NAME...    remove packages (@set: what only that set needed)
  search WORD...    find packages by name or description
  info NAME         show a package
  list              list installed packages, and count those on GitHub
  files NAME        list the files of an installed package
  owner FILE...     tell which installed package a file or a command is from
  configure NAME    do the first setup of a package that has one (mariadb,
                    postgresql, waydroid)
  check [NAME...]   look for missing or damaged files of installed packages
  unneeded          list packages that nothing needs any more
  hold [NAME...]    keep packages at their version (no name: list them)
  unhold NAME...    let them be updated again
  rollback [N]      go back to the system before an update (no number: list
                    them; in one started from the boot menu: keep it)
  clean             delete the downloaded packages, and old versions of the system
  refresh           only download the package list

options:
  --root DIR        work on the system mounted at DIR (default /)
  --yes             do not ask for confirmation
  --dry-run         show what would be done, change nothing
  --download-only   with install or update: download, change nothing
  --unneeded        with remove: also what only these packages needed;
                    without a name: everything that nothing needs
  --reinstall       install again packages that are up to date; with update:
                    also those only built again, without any change
  --force           remove even if other packages need it
  --jobs N          parallel downloads (default 8)
  --unverified      do not check signatures (packages and package list)
  --no-scripts      do not run package install scripts
  --time            print how long the command took";

struct Opts {
    root: PathBuf,
    yes: bool,
    dry_run: bool,
    download_only: bool,
    unneeded: bool,
    reinstall: bool,
    force: bool,
    jobs: usize,
    unverified: bool,
    no_scripts: bool,
    time: bool,
    command: String,
    args: Vec<String>,
}

fn parse_args() -> Result<Opts, String> {
    let mut o = Opts {
        root: PathBuf::from("/"),
        yes: false,
        dry_run: false,
        download_only: false,
        unneeded: false,
        reinstall: false,
        force: false,
        jobs: 8,
        unverified: false,
        no_scripts: false,
        time: false,
        command: String::new(),
        args: Vec::new(),
    };
    let args = std::env::args_os().skip(1).map(|a| a.into_string().map_err(|a| format!("{}: not UTF-8", a.display())));
    let mut it = args.collect::<Result<Vec<_>, _>>()?.into_iter();
    while let Some(a) = it.next() {
        match a.as_str() {
            "--root" => o.root = it.next().ok_or("--root needs a directory")?.into(),
            "--yes" | "-y" => o.yes = true,
            "--dry-run" => o.dry_run = true,
            "--download-only" => o.download_only = true,
            "--unneeded" => o.unneeded = true,
            "--reinstall" => o.reinstall = true,
            "--force" => o.force = true,
            "--unverified" => o.unverified = true,
            "--no-scripts" => o.no_scripts = true,
            "--time" => o.time = true,
            "--jobs" => {
                o.jobs = it
                    .next()
                    .and_then(|n| n.parse().ok())
                    .filter(|n| *n > 0)
                    .ok_or("--jobs needs a number")?
            }
            "-h" | "--help" => return Err(USAGE.into()),
            "help" if o.command.is_empty() => return Err(USAGE.into()),
            "--version" => return Err(format!("yoi {}", env!("CARGO_PKG_VERSION"))),
            s if s.starts_with('-') => return Err(format!("unknown option {s} (see yoi --help)")),
            s if o.command.is_empty() => o.command = s.to_string(),
            s => o.args.push(s.to_string()),
        }
    }
    if o.command.is_empty() {
        return Err(USAGE.into());
    }
    Ok(o)
}

fn main() -> ExitCode {
    let o = match parse_args() {
        Ok(o) => o,
        Err(msg) => {
            if msg.starts_with("usage") || msg.starts_with("yoi ") {
                say!("{msg}");
                return ExitCode::SUCCESS;
            }
            eprintln!("error: {msg}");
            return ExitCode::from(2);
        }
    };
    unsafe extern "C" {
        fn umask(mask: u32) -> u32;
    }
    // SAFETY: only sets the process's file mode mask. A root shell with
    // umask 077 would make the package database unreadable for users.
    unsafe { umask(0o022) };
    let start = Instant::now();
    let r = run(&o);
    if o.time {
        eprintln!("yoi {}: {:.3} s", o.command, start.elapsed().as_secs_f64());
    }
    match r {
        Ok(()) => ExitCode::SUCCESS,
        Err(msg) => {
            bar::clear();
            eprintln!("error: {msg}");
            ExitCode::FAILURE
        }
    }
}

fn cache_dir(o: &Opts) -> PathBuf {
    o.root.join("var/cache/yoi")
}

const COMMANDS: [&str; 16] = [
    "update", "install", "remove", "search", "info", "list", "files", "owner", "check", "unneeded", "hold",
    "unhold", "clean", "refresh", "rollback", "configure",
];

fn run(o: &Opts) -> Result<(), String> {
    // Doing something to everything instead would be a surprise.
    if !o.args.is_empty() && ["update", "list", "unneeded", "clean", "refresh"].contains(&o.command.as_str()) {
        let hint = if o.command == "update" { "; for one package: yoi install NAME" } else { "" };
        return Err(format!("yoi {} takes no names{hint}", o.command));
    }
    // Held from before the installed packages are read until the end, the
    // question included: what was read stays true.
    let _lock = match o.command.as_str() {
        "refresh" | "update" | "clean" | "unhold" => Some(lock(o)?),
        "install" | "remove" if !o.dry_run => Some(lock(o)?),
        "hold" if !o.args.is_empty() => Some(lock(o)?),
        "rollback" | "configure" => Some(lock(o)?),
        _ => None,
    };
    if ["update", "install", "remove"].contains(&o.command.as_str())
        && !o.dry_run
        && o.root == Path::new("/")
        && let Some(n) = snapshot::earlier()
    {
        if snapshot::going_back() {
            return Err("the system goes back at the next start: restart first, what changes before is lost".into());
        }
        return Err(format!(
            "this is the earlier version {n} of the system: what changes here is lost.\n       \
             To stay on it: sudo yoi rollback. For the current system: restart."
        ));
    }
    match o.command.as_str() {
        "refresh" => refresh(o).map(|_| ()),
        "update" => {
            let idx = refresh(o)?;
            let before = set_members(o);
            let done = update(o, idx).or_else(|e| once_more(o, e, || update(o, load_index(o)?)));
            done?;
            tidy(o);
            if stop::asked() {
                return Ok(());
            }
            before.map_or(Ok(()), |b| new_in_sets(o, &b))
        }
        "install" => install(o).or_else(|e| once_more(o, e, || install(o))),
        "remove" => remove(o),
        "search" => search(o),
        "info" => info(o),
        "list" => list(o),
        "files" => files(o),
        "owner" => owner(o),
        "configure" => configure(o),
        "check" => check(o),
        "unneeded" => unneeded(o),
        "hold" => hold(o),
        "unhold" => unhold(o),
        "clean" => clean(o),
        "rollback" => rollback(o),
        // The words of other package managers: the nearest of ours to
        // "uninstall" is "install".
        c @ ("uninstall" | "delete" | "purge" | "erase") => Err(format!("unknown command '{c}'. Did you mean remove?")),
        "upgrade" => Err("unknown command 'upgrade'. Did you mean update?".into()),
        "autoremove" => Err("unknown command 'autoremove'. Did you mean remove --unneeded?".into()),
        c => Err(match yoi2::index::nearest(c, COMMANDS.into_iter()).as_slice() {
            [] => format!("unknown command '{c}' (see yoi --help)"),
            near => format!("unknown command '{c}'. Did you mean {}?", near.join(", ")),
        }),
    }
}

fn lock(o: &Opts) -> Result<fs::File, String> {
    let dir = cache_dir(o);
    let denied = |e: io::Error| match e.kind() {
        io::ErrorKind::PermissionDenied => format!("this needs root: sudo yoi {}", o.command),
        _ => format!("{}: {e}", dir.display()),
    };
    fs::create_dir_all(&dir).map_err(denied)?;
    let f = fs::File::create(dir.join(".lock")).map_err(denied)?;
    f.try_lock().map_err(|_| "another yoi is running".to_string())?;
    Ok(f)
}

fn repos(o: &Opts) -> Result<Vec<fetch::Repo>, String> {
    let repos = fetch::binrepos(&o.root).map_err(|e| e.to_string())?;
    if repos.is_empty() {
        return Err("no binhost in /etc/yoi/binrepos.conf".to_string());
    }
    Ok(repos)
}

/// `f` for every repository at the same time.
fn each<T: Send>(repos: &[fetch::Repo], f: impl Fn(usize, &fetch::Repo) -> T + Sync) -> Vec<T> {
    std::thread::scope(|s| {
        let f = &f;
        let handles: Vec<_> = repos.iter().enumerate().map(|(i, r)| s.spawn(move || f(i, r))).collect();
        handles.into_iter().map(|h| h.join().unwrap_or_else(|e| std::panic::resume_unwind(e))).collect()
    })
}

/// Downloads every binhost's Packages (in parallel: the binhost is split over
/// several releases, C54) and merges them; each package keeps its binhost URI.
fn refresh(o: &Opts) -> Result<&'static Index, String> {
    let repos = repos(o)?;
    let dir = cache_dir(o);
    say!(":: downloading the package list from {} binhost(s)", repos.len());
    let client = Client::new();
    let raw = |i: usize| dir.join(if i == 0 { "Packages".to_string() } else { format!("Packages-{i}") });
    let tag_file = |i: usize| raw(i).with_extension("etag");
    // First line of the tag file: what was fetched, and whether it was checked.
    let origin = |r: &fetch::Repo| format!("{}{}", r.uri, if checked(o, r) { "" } else { " unchecked" });
    let signed_file = dir.join("signed");
    let mut accepted = lists::read_accepted(&fs::read_to_string(&signed_file).unwrap_or_default());
    let keys = keyring(o);
    let check = lists::Check { keys: &keys, accepted: &accepted };
    let first = &repos[0].uri;
    // Nothing here yet: everything will be needed.
    let (sums, bundle) = std::thread::scope(|s| {
        let bundle = (!raw(0).exists()).then(|| s.spawn(|| Bundle::fetch(&client, first)));
        (Sums::fetch(&client, first, &dir.join("sums")), bundle.and_then(|b| b.join().ok()))
    });
    let sums = sums.map_err(|e| e.to_string())?;
    // `None`: the list we have is current; else its tag, if that can tell.
    let wanted = each(&repos, |i, r| {
        let known = fs::read_to_string(tag_file(i)).ok().filter(|_| raw(i).exists());
        let tag = known.as_deref().and_then(|t| t.split_once('\n')).filter(|(from, _)| *from == origin(r)).map(|(_, t)| t);
        // Fetched before signatures were required: look again.
        let tag = tag.filter(|_| !(checked(o, r) && !accepted.contains_key(&r.uri)));
        // With the right origin only: an unchecked list must be fetched again.
        match tag.and_then(|_| sums.same(&r.uri, &raw(i))) {
            Some(true) => None,
            Some(false) => Some(None),
            None => Some(tag.map(str::to_string)),
        }
    });
    // For one or two lists, asking their releases is less to download.
    let many = || repos.iter().zip(&wanted).filter(|(r, w)| w.is_some() && sums.knows(&r.uri)).count() > 2;
    let bundle = bundle.unwrap_or_else(|| if many() { Bundle::fetch(&client, first) } else { Bundle::default() });
    let states = each(&repos, |i, r| {
        let Some(tag) = &wanted[i] else { return Ok(List::Same) };
        let check = checked(o, r).then_some(&check);
        bundle.list(&r.uri, &sums, check).map_or_else(|| lists::fetch(&client, &r.uri, tag.as_deref(), check, sums.complete()), Ok)
    });
    // Nothing below is written unless every list is good: the ones we have
    // stay in use, and the next run sees the same changes.
    let states = repos
        .iter()
        .zip(states)
        .map(|(r, s)| s.map_err(|e| format!("package list of {}: {e}", r.uri)))
        .collect::<Result<Vec<List>, String>>()?;
    // binrepos.conf also lists releases that are still to come (C54): a
    // missing one is empty, unless they all are.
    if states.iter().all(|s| matches!(s, List::Missing)) {
        return Err(format!("package list of {}: not found", repos[0].uri));
    }
    // Lists of releases that binrepos.conf no longer names.
    let extra = (repos.len()..).take_while(|i| raw(*i).exists()).count();
    let changed = extra > 0
        || states.iter().enumerate().any(|(i, s)| match s {
            List::Same => false,
            List::Missing => raw(i).exists(),
            List::New { .. } => true,
        });
    let cache = dir.join("index.bin");
    if !changed && let Ok(idx) = Index::read_cache(&cache, false) {
        say!("   {} packages, no change", idx.pkgs.len());
        return Ok(keep(idx));
    }
    // A stop between the lists and the cache must not look like "no change".
    let _ = fs::remove_file(&cache);
    for (r, s) in repos.iter().zip(&states) {
        if let List::New { signed: Some(time), .. } = s {
            accepted.insert(r.uri.clone(), *time);
        }
    }
    let text = |p: &Path, e: io::Error| format!("{}: {e}", p.display());
    let tmp = dir.join("signed.tmp");
    fs::write(&tmp, lists::write_accepted(&accepted)).and_then(|_| fs::rename(&tmp, &signed_file)).map_err(|e| text(&tmp, e))?;
    for i in repos.len()..repos.len() + extra {
        fs::remove_file(raw(i)).map_err(|e| text(&raw(i), e))?;
    }
    let mut header = Vec::new();
    let mut pkgs = Vec::new();
    for (i, (r, state)) in repos.iter().zip(states).enumerate() {
        let file = raw(i);
        let mut part = match state {
            List::Same => fs::read_to_string(&file)
                .map_err(|e| text(&file, e))
                .and_then(|t| Index::parse_packages(&t).map(Box::new))
                .inspect_err(|_| {
                    let _ = fs::remove_file(&file); // download it again next time
                })?,
            List::Missing => {
                let _ = fs::remove_file(&file);
                continue;
            }
            List::New { text: list, index, tag, .. } => {
                let _ = fs::remove_file(tag_file(i)); // never the new tag with the old list
                fs::write(&file, list).map_err(|e| text(&file, e))?;
                fs::write(tag_file(i), format!("{}\n{tag}", origin(r))).map_err(|e| text(&file, e))?;
                index
            }
        };
        if header.is_empty() {
            header = std::mem::take(&mut part.header);
        }
        pkgs.extend(part.into_pkgs(&r.uri));
    }
    let idx = Index::from_parts(header, pkgs);
    idx.write_cache(&cache).map_err(|e| text(&cache, e))?;
    say!("   {} packages", idx.pkgs.len());
    Ok(keep(idx))
}

/// Systems installed before 2026-12-29 have a copy of all recipes, the settings
/// of Portage for it, and two commands for the yoi of that time (C101).
fn tidy(o: &Opts) {
    let old = |f: &str| o.root.join(f);
    if o.dry_run || !old(yoi2::sets::SETS).is_dir() {
        return;
    }
    let repo = old("var/db/repos/yoicore");
    if repo.join(".git").exists() {
        say!(":: removing the recipes: yoi no longer needs them");
        let conf = ["repos.conf/yoicore.conf", "make.conf/00-yoicore.conf", "make.conf/50-yoi-cpu.conf", "make.profile"]
            .map(|f| old("etc/portage").join(f));
        let done = fs::remove_dir_all(&repo).and_then(|()| {
            conf.iter().try_for_each(|f| fs::remove_file(f).or_else(|e| if e.kind() == io::ErrorKind::NotFound { Ok(()) } else { Err(e) }))
        });
        if let Err(e) = done {
            say!("note: not removed: {e}");
        }
    }
    for f in ["usr/bin/ebuild", "usr/sbin/env-update"].map(old) {
        // Links are Portage's; the scripts are from its preinst.
        if fs::symlink_metadata(&f).is_ok_and(|m| m.is_file()) && fs::read_to_string(&f).is_ok_and(|t| t.contains("yoi update")) {
            let _ = fs::remove_file(f);
        }
    }
    if let Err(e) = new_places(o) {
        say!("note: the settings are not all in /etc/yoi yet, the next update tries again: {e}");
    }
}

/// Settings, lists and logs from before C140 go to our own directories, and
/// the account that ran the engine goes.  Each step is one rename, and yoi
/// reads both places: it may stop anywhere.
fn new_places(o: &Opts) -> io::Result<()> {
    let at = |f: &str| o.root.join(f);
    let names = vdb::names(&o.root)?;
    let has = |cp: &str| names.iter().any(|cpv| cp_of(cpv) == cp);
    // An older engine, or an older list of servers, still needs the old ones.
    if !has("app-admin/yoi-engine") || has("sys-apps/portage") || !at("etc/yoi/binrepos.conf").is_dir() {
        return Ok(());
    }
    let account = ["acct-user/portage", "acct-group/portage"];
    let mut used = false;
    if account.iter().any(|p| has(p)) {
        let inst = installed(o).map_err(io::Error::other)?;
        let gone: HashSet<usize> = (0..inst.len()).filter(|&i| account.contains(&cp_of(&inst[i].pkg.cpv))).collect();
        used = !resolve::broken_without(inst, &gone).is_empty();
        if !used {
            let mut owners = Owners::load(&o.root, inst)?;
            for i in gone {
                // Without its scripts: they lock the account, which goes below.
                merge::remove(&o.root, &inst[i], &mut owners, &Scripts::none())?;
            }
        }
    }
    let etc = at("etc/portage");
    if etc.is_dir() {
        // The rest is not the user's: the copy of our list for the yoi that
        // installed the new one, and what an engine that compiles had here.
        let servers = etc.join("binrepos.conf");
        if fs::read_to_string(servers.join("yoicore.conf")).is_ok_and(|t| t.contains("Moved to /etc/yoi"))
            && at("etc/yoi/binrepos.conf/yoicore.conf").exists()
        {
            fs::remove_file(servers.join("yoicore.conf"))?;
        }
        for f in fs::read_dir(&servers).into_iter().flatten().flatten() {
            if f.file_name().to_string_lossy().starts_with("._cfg") {
                fs::remove_file(f.path())?;
            }
        }
        for dir in ["gnupg", "savedconfig"].map(|d| etc.join(d)) {
            if dir.is_dir() {
                fs::remove_dir_all(dir)?;
            }
        }
        for dir in ["binrepos.conf", "make.conf", "profile", "sets"] {
            move_into(&etc.join(dir), &at("etc/yoi").join(dir))?;
        }
        // Without use here (package.use), but the user wrote it.
        if fs::remove_dir(&etc).is_err() {
            move_into(&etc, &at("etc/yoi/old"))?;
        }
        say!(":: your settings are in /etc/yoi now");
    }
    for f in [world::WORLD, world::WORLD_SETS] {
        let old = world::place(&o.root, f);
        if old != at(f) && old.exists() {
            fs::create_dir_all(at("var/lib/yoi"))?;
            fs::rename(old, at(f))?;
        }
    }
    for dir in ["var/lib/portage", "var/tmp/portage"].map(at) {
        if dir.is_dir() {
            fs::remove_dir_all(dir)?;
        }
    }
    move_into(&at("var/log/portage"), &at("var/log/yoi"))?;
    if o.root == Path::new("/") && !used {
        for (db, tool) in [("etc/passwd", "userdel"), ("etc/group", "groupdel")] {
            // Ours, not one of the same name that somebody made.
            let ours = |l: &str| l.starts_with("portage:") && l.split(':').nth(2) == Some("250");
            if fs::read_to_string(at(db))?.lines().any(ours) {
                let out = std::process::Command::new(tool).arg("portage").output()?;
                if !out.status.success() {
                    return Err(io::Error::other(format!("{tool}: {}", String::from_utf8_lossy(&out.stderr).trim())));
                }
            }
        }
        for dir in ["var/log/sandbox", "var/cache/edb"].map(at).into_iter().filter(|d| d.is_dir()) {
            std::os::unix::fs::chown(dir, Some(0), Some(0))?;
        }
    }
    Ok(())
}

/// Moves what `to` does not have yet, and `from` when nothing is left in it.
fn move_into(from: &Path, to: &Path) -> io::Result<()> {
    if fs::symlink_metadata(from).is_err() {
        return Ok(());
    }
    if fs::symlink_metadata(to).is_err() {
        fs::create_dir_all(to.parent().unwrap_or(to))?;
        return fs::rename(from, to);
    }
    if from.is_dir() && to.is_dir() {
        for f in fs::read_dir(from)? {
            let f = f?;
            move_into(&f.path(), &to.join(f.file_name()))?;
        }
        let _ = fs::remove_dir(from);
    }
    Ok(())
}

/// Whether the signatures of this binhost count.
fn checked(o: &Opts, r: &fetch::Repo) -> bool {
    r.verify_signature && !o.unverified
}

fn keyring(o: &Opts) -> Result<Keyring, String> {
    let path = std::env::var_os("YOI_KEYRING")
        .map(PathBuf::from)
        .unwrap_or_else(|| o.root.join("usr/share/openpgp-keys/yoicore.asc"));
    Keyring::load(&path)
        .map_err(|e| format!("signatures cannot be checked without the key of sec-keys/openpgp-keys-yoicore ({e})"))
}

fn keep<T>(v: T) -> &'static T {
    Box::leak(Box::new(v))
}

/// Kept until the end: freeing it takes longer than many a command.
fn load_index(o: &Opts) -> Result<&'static Index, String> {
    let path = cache_dir(o).join("index.bin");
    Index::read_cache(&path, o.command == "search").map(keep).map_err(|e| match e.kind() {
        io::ErrorKind::NotFound => "no package list yet: run `sudo yoi refresh`".into(),
        _ => format!("{}: {e}: run `sudo yoi refresh`", path.display()),
    })
}

fn installed(o: &Opts) -> Result<&'static [Installed], String> {
    let mut all = read_installed(o)?;
    rename_deps(o, &mut all)?;
    Ok(keep(all).as_slice())
}

/// [`installed`], with the names that the packages have in `idx`: a new name
/// is an update of the old one (C118).
fn installed_as(o: &Opts, idx: &Index) -> Result<&'static [Installed], String> {
    let mut all = read_installed(o)?;
    rename_deps(o, &mut all)?;
    moves::rename(&mut all, &moved(o, idx)?);
    Ok(keep(all).as_slice())
}

fn moves(o: &Opts) -> Result<moves::Moves, String> {
    moves::read(&o.root).map_err(|e| e.to_string())
}

/// The packages that `idx` has under a new name only, or under both while the
/// new one says that it replaces the other: an older yoi needs that one (C140).
fn moved(o: &Opts, idx: &Index) -> Result<moves::Moves, String> {
    let all = moves(o)?;
    let blocks = |new: &str, old: &str| {
        idx.versions(new).any(|p| p.rdepend.split_whitespace().any(|w| w.strip_prefix('!') == Some(old)))
    };
    let replaced = |name: &str| all.iter().any(|(old, new)| old == name && blocks(new, old));
    Ok(moves::made(&all, &|name| idx.contains_cp(name) && !replaced(name)))
}

/// A package that was not built again since still asks for the old names.
fn rename_deps(o: &Opts, all: &mut [Installed]) -> Result<(), String> {
    let moves = moves(o)?;
    if !moves.is_empty() {
        let made = {
            let here: HashSet<&str> = all.iter().map(|i| cp_of(&i.pkg.cpv)).collect();
            moves::made(&moves, &|name| here.contains(name))
        };
        moves::rename(all, &made);
    }
    Ok(())
}

/// The new names, in the lists of what the user asked for, holds and was
/// offered.
fn rename_lists(o: &Opts, idx: &Index) -> Result<(), String> {
    let made = moved(o, idx)?;
    if made.is_empty() || o.dry_run || o.download_only {
        return Ok(());
    }
    let names = vdb::names(&o.root).map_err(|e| format!("installed packages: {e}"))?;
    // One that could not be replaced keeps its lines.
    let mut done = made.clone();
    done.retain(|(old, _)| !names.iter().any(|cpv| cp_of(cpv) == old));
    for (file, made) in [(world::WORLD, &done), (world::HOLD, &done), (world::OFFERED, &made)] {
        let old = |l: &str| moves::renamed(l, made) != l;
        let lines = world::lines(&o.root, file).map_err(|e| e.to_string())?;
        let new: Vec<String> = lines.iter().filter(|l| old(l)).map(|l| moves::renamed(l, made)).collect();
        world::edit(&o.root, file, &new, &old).map_err(|e| format!("{file}: {e}"))?;
    }
    Ok(())
}

fn read_installed(o: &Opts) -> Result<Vec<Installed>, String> {
    let mut all = vdb::read_all(&o.root).map_err(|e| format!("installed packages: {e}"))?;
    let damaged: Vec<usize> = (0..all.len()).filter(|&i| all[i].is_damaged()).collect();
    if o.command != "check" && !damaged.is_empty() {
        // The garbage would hide which package it is.
        all.iter_mut().filter(|i| vdb::is_damaged(&i.pkg.slot)).for_each(|i| i.pkg.slot.clear());
        if let Ok(idx) = load_index(o) {
            find_slots(idx, &mut all, &damaged);
        }
        // What they need is not known: `remove` would take it away.
        if !(o.command == "install" && o.reinstall) {
            let name = |p: &yoi2::index::Pkg| match p.slot_name() {
                "0" => cp_of(&p.cpv).to_string(),
                slot => format!("{}:{slot}", cp_of(&p.cpv)),
            };
            let list = |f: &dyn Fn(&yoi2::index::Pkg) -> String, sep: &str| damaged.iter().map(|&i| f(&all[i].pkg)).collect::<Vec<_>>().join(sep);
            return Err(format!(
                "damaged in /var/db/pkg, the list of installed packages: {}\n       To repair: sudo yoi --reinstall install {}",
                list(&|p| p.cpv.clone(), ", "),
                list(&name, " ")
            ));
        }
    }
    if let Some(u) = unfinished(o)? {
        // An entry that a power cut emptied.
        for p in all.iter_mut().map(|i| &mut i.pkg).filter(|p| p.slot.is_empty()) {
            p.slot = u.packages.get(&p.cpv).cloned().unwrap_or_default();
        }
    }
    Ok(all)
}

/// The slot of a damaged entry that lost it, else its repair would install another
/// one beside it: that of the same version in the list, or of the next later
/// one that no other installed version has.
fn find_slots(idx: &Index, all: &mut [Installed], damaged: &[usize]) {
    for &i in damaged.iter().filter(|&&i| all[i].pkg.slot.is_empty()).collect::<Vec<_>>() {
        let (p, cp) = (&all[i].pkg, cp_of(&all[i].pkg.cpv));
        let taken: Vec<&str> = all.iter().filter(|j| cp_of(&j.pkg.cpv) == cp && !j.pkg.slot.is_empty()).map(|j| j.pkg.slot_name()).collect();
        let ids = || idx.version_ids(cp).map(|k| &idx.pkgs[k]);
        let later = |q: &&yoi2::index::Pkg| q.cpv().version > p.cpv().version && !taken.contains(&q.slot_name());
        if let Some(q) = ids().find(|q| q.cpv == p.cpv).or_else(|| ids().rev().find(later)) {
            all[i].pkg.slot = q.slot_name().into();
        }
    }
}

fn unfinished(o: &Opts) -> Result<Option<Unfinished>, String> {
    Unfinished::read(&o.root).map_err(|e| e.to_string())
}

const NO_ANSWER: &str = "no answer: nothing was changed (--yes answers yes)";

fn confirm(o: &Opts, question: &str) -> Result<bool, String> {
    if o.yes {
        return Ok(true);
    }
    print!("{question} [Y/n] ");
    let _ = io::stdout().flush();
    let mut line = String::new();
    // End of input (cron, </dev/null) is not a yes.
    if !io::stdin().lock().read_line(&mut line).is_ok_and(|n| n > 0) {
        return Err(NO_ANSWER.into());
    }
    Ok(matches!(line.trim().to_lowercase().as_str(), "" | "y" | "yes"))
}

fn mib(n: u64) -> String {
    format!("{:.1} MiB", n as f64 / 1048576.0)
}

const REPUBLISHED: &str = "\n       The packages were published again: sudo yoi refresh, then the same command.";

/// A file of our list may be gone from the binhost, or replaced by a newer build:
/// nothing is installed yet, so start again with the new list.
fn once_more(o: &Opts, e: String, run: impl Fn() -> Result<(), String>) -> Result<(), String> {
    if !e.ends_with(REPUBLISHED) {
        return Err(e);
    }
    say!("note: some packages have just been published again: starting over with the new list");
    refresh(o)?;
    run()
}

fn install(o: &Opts) -> Result<(), String> {
    if o.args.is_empty() {
        return Err("install what? (yoi install NAME...)".into());
    }
    // No list yet, or one that another version of yoi wrote.
    let idx = load_index(o).or_else(|e| if o.dry_run { Err(e) } else { refresh(o) })?;
    let inst = installed_as(o, idx)?;
    let moved = moved(o, idx)?;
    let args: Vec<String> = o.args.iter().map(|w| moves::renamed(w, &moved)).collect();
    let mut r = resolver(o, idx, inst)?;
    let mut words = yoi2::sets::expand(&o.root, &args)?;
    words.iter_mut().for_each(|w| *w = moves::renamed(w, &moved));
    // Installed from the system image but not on the binhost (the base
    // system): nothing to do for it.
    words.retain(|w| {
        let Ok(a) = Atom::parse(w) else { return true };
        if r.is_provided(&a) {
            say!("{w} is in package.provided");
            return false;
        }
        let kept = !w.contains('/')
            || idx.contains_cp(&a.cp())
            || !inst.iter().any(|i| a.matches(&i.pkg.candidate()));
        if !kept {
            say!("{w} is installed (not in the package list)");
        }
        kept
    });
    let targets = words
        .iter()
        .map(|w| r.target_atom(w))
        .collect::<Result<Vec<Atom>, String>>()?;
    let plan = r.install(&targets).map_err(|e| e.join("\n       "))?;
    // `yoi install steam` finds a Python module, not the game store.
    for (w, a) in words.iter().zip(&targets).filter(|(w, a)| !plan.steps.is_empty() && !w.contains('/') && yoi2::index::side(&a.cp())) {
        if let Some(p) = idx.versions(&a.cp()).next() {
            say!("note: {w} is {} here: {}. Programs that yoi does not have: flatpak search {w}", a.cp(), p.desc.trim_end_matches('.'));
        }
    }
    // Worked out while the packages come: nobody waits for it.
    let updates = (!plan.steps.is_empty() && !o.reinstall && !o.dry_run).then(|| std::thread::spawn(|| if r.any_update() { r.update_all().ok() } else { None }));
    for p in &plan.up_to_date {
        say!("{p} is up to date");
    }
    let (sets, names): (Vec<&String>, Vec<&String>) = args.iter().partition(|w| w.starts_with('@'));
    let asked: Vec<Atom> = names.iter().filter_map(|w| r_atom(idx, inst, w)).collect();
    let sets: Vec<String> = sets.into_iter().cloned().collect();
    // A system from before this list gets it from `yoi update`, which must
    // still name what its older sets gained.
    let known = o.root.join(world::OFFERED).exists()
        || world::lines(&o.root, world::WORLD_SETS).map_err(|e| e.to_string())?.is_empty();
    // Before the installation, which may bring newer sets.
    let members = if known { yoi2::sets::expand(&o.root, &sets)? } else { Vec::new() };
    // Portage's record of what the user asked for, not a dependency.
    // Repairing an installed package is not asking for it.
    let record = |wanted: &dyn Fn(&Atom) -> bool| -> Vec<String> {
        asked
            .iter()
            .filter(|a| !(o.reinstall && inst.iter().any(|i| a.matches(&i.pkg.candidate()))) && wanted(a))
            .map(|a| a.slot.as_ref().map_or_else(|| a.cp(), |s| format!("{}:{s}", a.cp())))
            .collect()
    };
    let done = apply(o, idx, inst, &plan).inspect_err(|_| {
        // What was installed before the error was asked for too.
        let whole = record(&|a| {
            plan.steps.iter().map(|s| &idx.pkgs[s.pkg])
                .any(|p| a.matches(&p.candidate()) && o.root.join(vdb::VDB).join(&p.cpv).exists())
        });
        let _ = world::edit(&o.root, world::WORLD, &whole, &|_| false);
    })?;
    if done {
        let atoms = record(&|_| true);
        for (file, add) in [(world::WORLD, atoms), (world::WORLD_SETS, sets), (world::OFFERED, members)] {
            world::edit(&o.root, file, &add, &|_| false).map_err(|e| format!("{file}: {e}"))?;
        }
    }
    rename_lists(o, idx)?;
    if unfinished(o)?.is_some() {
        say!("note: an earlier update was interrupted: sudo yoi update finishes it");
    } else if let Some(Ok(Some(all))) = updates.map(|t| t.join()) {
        let n = all.steps.iter().filter(|s| !plan.steps.iter().any(|done| done.pkg == s.pkg)).count();
        match n {
            0 => {}
            1 => say!("note: 1 update is waiting; a new program may need it: sudo yoi update"),
            n => say!("note: {n} updates are waiting; a new program may need them: sudo yoi update"),
        }
    }
    Ok(())
}

fn resolver<'a>(o: &Opts, idx: &'a Index, inst: &'a [Installed]) -> Result<Resolver<'a>, String> {
    let mut r = Resolver::new(idx, inst);
    r.held = held(o)?;
    let moves = moves(o)?;
    let new: Vec<String> = r.held.iter().flat_map(|h| moves::later(h, &moves)).collect();
    r.held.extend(new);
    r.moved = (0..inst.len()).filter(|&j| !inst[j].dir.ends_with(&inst[j].pkg.cpv)).collect();
    r.reinstall = o.reinstall;
    r.unfinished = unfinished(o)?.into_iter().flat_map(|u| u.packages.into_keys()).collect();
    r.provided = world::provided(&o.root).map_err(|e| e.to_string())?;
    r.roots = roots_without(o, &[]).unwrap_or_else(|e| {
        say!("note: {e}; every installed package counts as asked for");
        inst.iter().filter_map(|i| Atom::parse(&format!("{}:{}", cp_of(&i.pkg.cpv), i.pkg.slot_name())).ok()).collect()
    });
    Ok(r)
}

fn r_atom(idx: &Index, inst: &[Installed], word: &str) -> Option<Atom> {
    Resolver::new(idx, inst).target_atom(word).or_else(|_| Atom::parse(word)).ok()
}

fn held(o: &Opts) -> Result<HashSet<String>, String> {
    Ok(world::lines(&o.root, world::HOLD).map_err(|e| e.to_string())?.into_iter().collect())
}

fn update(o: &Opts, idx: &Index) -> Result<(), String> {
    let cut = unfinished(o)?.is_some();
    if cut {
        say!(":: the last update was interrupted: this one finishes it");
    }
    let inst = installed_as(o, idx)?;
    let plan = resolver(o, idx, inst)?.update_all().map_err(|e| e.join("\n       "))?;
    let done = apply(o, idx, inst, &plan)?;
    rename_lists(o, idx)?;
    if cut && done {
        let mut left = unfinished(o)?.unwrap_or_default();
        // A script failed again; the others cannot be had any more: the plan
        // said so.
        left.packages.retain(|p, _| plan.steps.iter().any(|s| idx.pkgs[s.pkg].cpv == *p));
        if left.packages.is_empty() {
            left.version = None;
        }
        if std::mem::take(&mut left.flush) {
            snapshot::flush_on_commit(&o.root, false); // with nothing to install
        }
        left.write(&o.root).map_err(|e| e.to_string())?;
    }
    if let Some(waiting) = &plan.waiting {
        say!("{waiting}");
    } else if plan.steps.is_empty() && (done || !cut) {
        say!("everything is up to date");
    }
    if !o.dry_run && !o.download_only {
        let inst = installed(o)?;
        // The next update removes old kernels itself.
        let other = |i: &&usize| cp_of(&inst[**i].pkg.cpv) != kernels::KERNEL;
        let n = not_needed(o, inst).map_or(0, |list| list.iter().filter(other).count());
        if n > 0 {
            say!("note: nothing needs {n} of the installed packages any more: sudo yoi remove --unneeded");
        }
    }
    Ok(())
}

/// Before the first change of an update; an update without it is still better
/// than none. `before`: the version kept by one that was interrupted; another
/// would push out the last good one, a try at a time.
fn keep_version(o: &Opts, n: usize, before: Option<u32>) -> Option<u32> {
    static KEPT: OnceLock<Option<u32>> = OnceLock::new();
    if o.root != Path::new("/") || snapshot::running().is_none() {
        return None;
    }
    let s = if n == 1 { "" } else { "s" };
    let lost = |e: String| format!("no way back from this update: {e}");
    let keep = || {
        let store = Store::open().map_err(lost)?;
        if let Some(id) = before.filter(|id| store.list().iter().any(|v| v.0 == *id)) {
            say!(":: the system from before the interrupted update is still kept: version {id} (sudo yoi rollback)");
            return Ok(id);
        }
        let versions = || store.list().iter().map(|v| v.0.to_string()).collect::<Vec<_>>();
        let had = versions();
        let id = store.take(&format!("before the update of {n} package{s}")).map_err(|e| {
            let left = versions();
            let gone: Vec<String> = had.into_iter().filter(|v| !left.contains(v)).collect();
            let gone = if gone.is_empty() { String::new() } else { format!("\n      Deleted to make room: version {}", gone.join(", ")) };
            match left.is_empty() {
                true => lost(e) + &gone,
                false => format!("the system as it is now is not kept: {e}{gone}\n      Still there: version {} (sudo yoi rollback)", left.join(", ")),
            }
        })?;
        say!(":: the system as it is now is kept: version {id} (sudo yoi rollback)");
        Ok(id)
    };
    *KEPT.get_or_init(|| keep().map_err(|e: String| say!("note: {e}")).ok())
}

/// Deletes the oldest versions when the download would not fit beside them.
fn room_to_download(cache: &Path, size: u64, spare: Option<u32>) {
    // `yoi clean` may have removed the directory.
    let _ = fs::create_dir_all(cache);
    if snapshot::free(cache).is_ok_and(|free| free >= size) {
        return;
    }
    let room = || {
        let store = Store::open()?;
        let had = store.list();
        let done = store.make_room_for(size, spare);
        let left = store.list();
        let gone: Vec<String> = had.iter().filter(|v| !left.iter().any(|l| l.0 == v.0)).map(|v| v.0.to_string()).collect();
        if !gone.is_empty() {
            say!("note: deleted to make room: version {}", gone.join(", "));
        }
        done
    };
    if let Err(e) = room() {
        say!("note: {e}");
    }
}

fn rollback(o: &Opts) -> Result<(), String> {
    if o.root != Path::new("/") || o.args.len() > 1 {
        return Err("usage: sudo yoi rollback [NUMBER]".into());
    }
    let store = Store::open()?;
    let (list, running) = (store.list(), snapshot::earlier());
    let id = match o.args.first() {
        Some(n) => n.parse().map_err(|_| format!("{n} is not a number"))?,
        None => match running.filter(|_| !snapshot::going_back()) {
            Some(n) => n,
            None if list.is_empty() => {
                say!("no earlier version yet: each yoi update keeps one");
                return Ok(());
            }
            None => {
                if snapshot::going_back() {
                    say!("The system goes back at the next start: restart the computer.\n");
                }
                say!("Earlier versions of the system:");
                for (id, info) in &list {
                    say!("  {id}  {info}");
                }
                say!("\nTo go back to one: sudo yoi rollback NUMBER");
                return Ok(());
            }
        },
    };
    let info = list.iter().find(|v| v.0 == id).map(|v| &v.1).ok_or(format!("there is no version {id}: see yoi rollback"))?;
    say!("The system goes back to version {id}: {info}");
    say!("Programs, settings of the system and passwords become those of then. Your files");
    say!("in /home and your Flatpak programs stay. The system of now is kept too.");
    if o.dry_run || !confirm(o, "\nProceed?")? {
        return Ok(());
    }
    say!(":: going back: do not switch the computer off");
    stop::catch(); // stopped halfway, /boot would not fit the system
    let now = store.go_back(id, running)?;
    say!(":: done: restart the computer. (The system of now is version {now}.)");
    Ok(())
}

/// The packages in the sets the user installed.
fn set_members(o: &Opts) -> Result<Vec<String>, String> {
    let sets: Vec<String> = world::lines(&o.root, world::WORLD_SETS).map_err(|e| e.to_string())?.into_iter().collect();
    yoi2::sets::expand(&o.root, &sets)
}

/// Offers what the user's sets gained, once: a package of a set that the user
/// removed does not come back. `before`: the members when this run started.
fn new_in_sets(o: &Opts, before: &[String]) -> Result<(), String> {
    let mut words = set_members(o)?;
    let offered = world::lines(&o.root, world::OFFERED).map_err(|e| e.to_string())?;
    let mut once = HashSet::new(); // several sets can have it
    words.retain(|w| !offered.contains(w) && once.insert(w.clone()));
    if words.is_empty() || o.download_only {
        return Ok(());
    }
    let idx = load_index(o)?;
    let inst = installed_as(o, idx)?;
    let mut r = resolver(o, idx, inst)?;
    let atoms = words.iter().map(|w| Atom::parse(w)).collect::<Result<Vec<Atom>, String>>()?;
    let here = |a: &Atom| r.is_provided(a) || inst.iter().any(|i| cp_of(&i.pkg.cpv) == a.cp());
    // What the repository does not have yet is offered when it does.
    let (mut seen, mut new): (Vec<String>, Vec<Atom>) = (Vec::new(), Vec::new());
    for (w, a) in words.into_iter().zip(atoms) {
        let here = here(&a);
        if here || idx.contains_cp(&a.cp()) {
            seen.push(w);
        }
        if !here && idx.contains_cp(&a.cp()) {
            new.push(a);
        }
    }
    let known = o.root.join(world::OFFERED).exists();
    if r.install(&new).is_err() {
        // One that cannot be installed must not keep the others away.
        let mut fit = Vec::new();
        for a in new {
            fit.push(a);
            if let Err(e) = resolver(o, idx, inst)?.install(&fit) {
                let a = fit.pop().unwrap();
                say!("note: {} of your sets cannot be installed now: {}", a.name, e.join("\n      "));
                // Without a list the user may have removed it: never by itself.
                seen.retain(|w| !known || *w != a.to_string());
            }
        }
        new = fit;
    }
    let names = |list: &[Atom], sep: &str| list.iter().map(|a| a.name.as_str()).collect::<Vec<_>>().join(sep);
    // A system from before this list: new, or removed by the user? Only the
    // user knows, and with --yes nobody asks.
    let mut unsure = Vec::new();
    let asks = !o.yes && !o.dry_run;
    if !known && !asks {
        (unsure, new) = new.into_iter().partition(|a| before.contains(&a.to_string()));
    }
    let mut answered = true;
    if !new.is_empty() {
        if known || !asks {
            say!("\n:: new in the sets you installed: {}", names(&new, ", "));
        } else {
            say!("\n:: your sets have these packages, but they are not installed (new, or removed by you): {}", names(&new, ", "));
            say!("   Asked only once. For some of them: answer n, then sudo yoi install NAME");
        }
        let plan = resolver(o, idx, inst)?.install(&new).map_err(|e| e.join("\n       "))?;
        answered = apply(o, idx, inst, &plan)
            // The update before it was made.
            .map_err(|e| if e == NO_ANSWER { "no answer: these were not installed".into() } else { e })? || io::stdin().is_terminal();
    }
    if !unsure.is_empty() {
        say!("note: not installed, though your sets have them: {}", names(&unsure, ", "));
        say!("      To install them: sudo yoi install {}", names(&unsure, " "));
        say!("      To be asked once instead: sudo yoi update");
        return Ok(());
    }
    if o.dry_run || !answered {
        return Ok(());
    }
    world::edit(&o.root, world::OFFERED, &seen, &|_| false).map_err(|e| format!("{}: {e}", world::OFFERED))
}

/// Shows the plan and carries it out; false: the user did not want it.
fn apply(o: &Opts, idx: &Index, inst: &[Installed], plan: &Plan) -> Result<bool, String> {
    if plan.steps.is_empty() {
        for w in &plan.warnings {
            say!("note: {w}");
        }
        return Ok(!o.dry_run && !o.download_only);
    }
    let size: u64 = plan.steps.iter().map(|s| idx.pkgs[s.pkg].size).sum();
    say!("\nPackages ({}):", plan.steps.len());
    for s in &plan.steps {
        let p = &idx.pkgs[s.pkg];
        match s.replaces {
            Some(j) => say!("  {}  (was {})", p.cpv, inst[j].pkg.cpv().version),
            None => say!("  {}", p.cpv),
        }
    }
    if plan.steps.iter().any(|s| !s.removes.is_empty()) {
        say!("\nRemoved, because a new package blocks them:");
        for s in &plan.steps {
            for (j, _) in &s.removes {
                say!("  {}  (blocked by {})", inst[*j].pkg.cpv, idx.pkgs[s.pkg].cpv);
            }
        }
    }
    let old = if o.command == "update" && !o.download_only { old_kernels(o, inst, plan)? } else { Vec::new() };
    if !old.is_empty() {
        say!("\nRemoved, because newer kernels are there:");
        old.iter().for_each(|&j| say!("  {}", inst[j].pkg.cpv));
    }
    // "not in the repository, kept"
    let leaves = |w: &str| old.iter().any(|&j| w.strip_prefix(inst[j].pkg.cpv.as_str()).is_some_and(|w| w.starts_with(':')));
    for w in plan.warnings.iter().filter(|w| !leaves(w)) {
        say!("note: {w}");
    }
    say!("\nDownload size: {}", mib(size));
    if o.dry_run || !confirm(o, "\nProceed?")? {
        return Ok(false);
    }
    // The desktops sleep after some minutes without a key. `cat` ends with yoi,
    // however yoi ends; without elogind nothing is held, and nothing fails.
    let _awake = (o.root == Path::new("/")).then(|| {
        std::process::Command::new("elogind-inhibit")
            .args(["--what=sleep", "--mode=block", "--who=yoi", "--why=Programs are being installed", "cat"])
            .stdin(std::process::Stdio::piped())
            .stdout(std::process::Stdio::null())
            .stderr(std::process::Stdio::null())
            .spawn()
    });
    let scripts = scripts(o);
    scripts.prepare(&o.root, plan.steps.iter().map(|s| idx.pkgs[s.pkg].defined_phases.as_str()), &["preinst", "postinst"]);
    let keys = if repos(o)?.iter().any(|r| checked(o, r)) { Some(keyring(o)?) } else { None };
    // Unpacked files of a run that was cut short: we hold the lock.
    let _ = fs::remove_dir_all(merge::stage_root(&o.root));
    let cache = cache_dir(o).join("pkgs");
    let jobs: Vec<Job> = plan
        .steps
        .iter()
        .map(|s| {
            let p = &idx.pkgs[s.pkg];
            Job { pkg: p, url: format!("{}/{}", p.base, p.path), dest: cache.join(&p.path) }
        })
        .collect();
    let n = plan.steps.len();
    let cpv = |k: usize| idx.pkgs[plan.steps[k].pkg].cpv.as_str();
    let snapshot = o.command == "update" && o.root == Path::new("/") && snapshot::running().is_some();
    // Packages are unpacked ahead, in parallel (bounded), and merged in order.
    let workers = std::thread::available_parallelism().map_or(2, |w| w.get());
    // How far: a big package must not make the others wait, nor all of them
    // fill the disk twice.
    let start: Vec<u64> = jobs.iter().scan(0, |sum, j| Some(std::mem::replace(sum, *sum + j.pkg.size))).collect();
    let too_far = |k: usize, done: usize| k >= done + 2 * workers && start[k] - start[done] > 256 << 20;
    let (merged, stop) = (AtomicUsize::new(0), AtomicBool::new(false));
    // The packages that are here and right, but not unpacked yet.
    let gate = (Mutex::new(BTreeSet::new()), Condvar::new());
    let wake = || {
        let _g = gate.0.lock().unwrap();
        gate.1.notify_all();
    };
    // An unpacked package goes nowhere before all of them are right.
    let ahead = |k: usize| {
        gate.0.lock().unwrap().insert(k);
        gate.1.notify_all();
    };
    let mut left = unfinished(o)?.unwrap_or_default();
    // By name: a newer version may take the place of the one that was cut.
    let cut: HashSet<String> = left.packages.keys().map(|p| cp_of(p).to_string()).collect();
    let mut changed = None; // the owners, once files of the system may have changed
    let result = std::thread::scope(|sc| {
        let (tx, rx) = mpsc::channel::<(usize, Result<merge::Image, String>)>();
        for w in 0..if o.download_only { 0 } else { workers.min(n) } {
            let tx = tx.clone();
            let (merged, stop, gate, jobs, too_far) = (&merged, &stop, &gate, &jobs, &too_far);
            sc.spawn(move || loop {
                let mut here = gate.0.lock().unwrap();
                let k = loop {
                    if stop.load(Ordering::Acquire) || merged.load(Ordering::Acquire) == n {
                        return;
                    }
                    // In order, but one thread begins with the biggest: all
                    // would wait for it if it began at its turn.
                    let done = merged.load(Ordering::Acquire);
                    let mut near = here.iter().copied().take_while(|k| !too_far(*k, done));
                    let next = if w == 1 { near.max_by_key(|k| jobs[*k].pkg.size) } else { near.next() };
                    match next {
                        Some(k) => break k,
                        None => here = gate.1.wait(here).unwrap(),
                    }
                };
                here.remove(&k);
                drop(here);
                let r = merge::unpack(&o.root, &jobs[k].dest, cpv(k)).map_err(|e| trouble(cpv(k), e));
                let _ = tx.send((k, r));
            });
        }
        drop(tx);
        let load = (!o.download_only).then(|| sc.spawn(|| Owners::load(&o.root, inst)));
        let download = || {
            say!(":: downloading");
            // Each one is checked while others are still on their way.
            let bad = Mutex::new(Vec::new());
            let errors = fetch::fetch_all(&Client::new(), &jobs, o.jobs, false, &|k, job| match genuine(keys.as_ref(), job) {
                Err(e) => bad.lock().unwrap().push(format!("{} {e}", job.pkg.cpv)),
                // Not into the version of now, which the update keeps.
                Ok(()) if !snapshot => ahead(k),
                Ok(()) => {}
            });
            if !errors.is_empty() {
                let hint = if errors.iter().any(|e| fetch::outdated(e)) { REPUBLISHED } else { "" };
                return Err(errors.join("\n       ") + hint);
            }
            let mut errors = bad.into_inner().unwrap();
            errors.sort();
            if let Some(first) = errors.first() {
                let more = match errors.len() - 1 {
                    0 => String::new(),
                    n => format!(" (and {n} more packages fail this check)"),
                };
                return Err(format!("nothing was installed, because {first}{more}"));
            }
            match &keys {
                Some(_) => say!(":: all signatures are right"),
                None => say!(":: signatures not checked (checksums from the package list only)"),
            }
            Ok(())
        };
        let mut ready = HashMap::new();
        let mut merge = |owners: &mut Owners| {
            for (k, (s, job)) in plan.steps.iter().zip(&jobs).enumerate() {
                let r = loop {
                    if let Some(r) = ready.remove(&k) {
                        break r;
                    }
                    let (i, r) = rx.recv().map_err(|_| format!("{}: not unpacked", cpv(k)))?;
                    ready.insert(i, r);
                };
                let files = r?;
                if stop::asked() {
                    return Err(format!("stopped: {k} of {n} packages installed; the same command does the rest"));
                }
                let uninstall = |first: bool, owners: &mut Owners| {
                    s.removes.iter().filter(|r| r.1 == first).try_for_each(|r| remove_one(o, &inst[r.0], owners, &scripts))
                };
                if s.removes.iter().any(|r| r.1) {
                    merge::collides(&o.root, &files, cpv(k), s.replaces.map(|j| &inst[j]), owners).map_err(|e| trouble(cpv(k), e))?;
                }
                uninstall(true, owners)?;
                if !bar::step("installing", k + 1, n, cpv(k)) {
                    say!("({}/{n}) installing {}", k + 1, cpv(k));
                }
                let old = s.replaces.map(|j| &inst[j]);
                owners.cut = cut.contains(cp_of(cpv(k)));
                let notes = merge::install(&o.root, &job.dest, &idx.pkgs[s.pkg], old, owners, &scripts, Some(files))
                    .map_err(|e| trouble(cpv(k), e))?;
                for note in notes {
                    say!("  note: {note}");
                }
                uninstall(false, owners)?;
                merged.fetch_add(1, Ordering::Release);
                wake();
            }
            Ok::<(), String>(())
        };
        let result = (|| {
            if snapshot {
                room_to_download(&cache, fetch::missing(&jobs), left.version);
            }
            download()?;
            if o.download_only {
                say!("downloaded to {}", cache.display());
                return Ok(false);
            }
            let mut owners = load.unwrap().join().unwrap_or_else(|e| std::panic::resume_unwind(e)).map_err(|e| e.to_string())?;
            if o.command == "update" {
                // First: /boot needs room for the version to keep and the new kernel.
                let mut stay: Vec<&Installed> = inst.iter().collect();
                for &j in &old {
                    match remove_one(o, &inst[j], &mut owners, &scripts) {
                        Ok(()) => stay.retain(|p| p.dir != inst[j].dir),
                        Err(e) => say!("note: {e}"),
                    }
                }
                clean_boot(o, stay.into_iter());
                left.version = keep_version(o, n, left.version);
            }
            left.packages.extend(plan.steps.iter().map(|s| &idx.pkgs[s.pkg]).map(|p| (p.cpv.clone(), p.slot_name().to_string())));
            // Also what a killed yoi left on.
            left.flush |= snapshot::flush_on_commit(&o.root, true);
            if let Err(e) = left.write(&o.root) {
                if left.flush {
                    snapshot::flush_on_commit(&o.root, false);
                }
                return Err(format!("nothing was installed: var/lib/yoi: {e}"));
            }
            if snapshot {
                (0..n).for_each(&ahead);
            }
            let leaving = plan.steps.iter().flat_map(|s| s.replaces.into_iter().chain(s.removes.iter().map(|r| r.0)));
            owners.leaving = leaving.map(|j| inst[j].pkg.cpv.clone()).collect();
            owners.restore = o.reinstall;
            stop::catch();
            let result = merge(&mut owners);
            changed = Some(owners);
            result.map(|_| true)
        })();
        stop.store(true, Ordering::Release);
        wake();
        result
    });
    if result.is_err() {
        for k in 0..n {
            let _ = fs::remove_dir_all(merge::stage_dir(&o.root, cpv(k)));
        }
    }
    let Some(mut owners) = changed else { return result };
    // After an error too: programs not updated yet keep their libraries.
    let cleaned = merge::drop_old_libs(&o.root, &mut owners).map_err(|e| format!("old libraries: {e}"));
    for note in cleaned.iter().flatten() {
        say!("note: {note}");
    }
    let failed = finish(&o.root, &owners, &scripts);
    stop::release();
    let ok = result.is_ok() && cleaned.is_ok();
    // These are whole, and on the disk; the others count only if they are there.
    let whole: HashSet<&str> = (0..merged.into_inner()).map(cpv).collect();
    left.packages.retain(|p, _| (failed.contains(p) || !whole.contains(p.as_str())) && o.root.join(vdb::VDB).join(p).exists());
    if ok && o.command == "update" && left.packages.is_empty() {
        left.version = None;
    }
    if std::mem::take(&mut left.flush) {
        snapshot::flush_on_commit(&o.root, false);
    }
    if let Err(e) = left.write(&o.root) {
        say!("note: var/lib/yoi: {e}");
    }
    if ok {
        for j in &jobs {
            let _ = fs::remove_file(&j.dest);
        }
    }
    if result.is_ok() {
        say!(":: {n} package{} installed", if n == 1 { "" } else { "s" });
    }
    result.and(cleaned.map(|_| true))
}

/// The kernels that an update removes (C114).
fn old_kernels(o: &Opts, inst: &[Installed], plan: &Plan) -> Result<Vec<usize>, String> {
    let mut old = kernels::sort(&o.root, inst).1;
    // Without a list of what the user asked for, none.
    if old.is_empty() || held(o)?.contains(kernels::KERNEL) {
        return Ok(Vec::new());
    }
    let Ok(roots) = roots_without(o, &[]) else { return Ok(Vec::new()) };
    let asked = best_matching(inst, &roots);
    let planned = |j| plan.steps.iter().any(|s| s.replaces == Some(j) || s.removes.iter().any(|r| r.0 == j));
    let mut gone = HashSet::new();
    old.retain(|&j| {
        gone.insert(j);
        let goes = !asked.contains(&j) && !planned(j) && resolve::broken_without(inst, &gone).is_empty();
        goes || !gone.remove(&j)
    });
    Ok(old)
}

fn clean_boot<'a>(o: &Opts, inst: impl Iterator<Item = &'a Installed>) {
    match kernels::clean_boot(&o.root, inst) {
        Ok(0) => {}
        Ok(n) => say!(":: /boot: the files of {n} old kernel{} are deleted", if n == 1 { "" } else { "s" }),
        Err(e) => say!("note: old kernels in /boot: {e}"),
    }
}

fn remove_one(o: &Opts, p: &Installed, owners: &mut Owners, scripts: &Scripts) -> Result<(), String> {
    if !bar::shown() {
        say!("removing {}", p.pkg.cpv);
    }
    for note in merge::remove(&o.root, p, owners, scripts).map_err(|e| trouble(&p.pkg.cpv, e))? {
        say!("  note: {note}");
    }
    Ok(())
}

fn trouble(cpv: &str, e: io::Error) -> String {
    match e.kind() {
        io::ErrorKind::StorageFull => format!("{cpv}: the disk is full, not installed (`sudo yoi clean` makes room)"),
        // yoi's own messages name the package.
        _ if e.raw_os_error().is_none() && e.to_string().contains(cpv) => e.to_string(),
        _ => format!("{cpv}: {e}"),
    }
}

/// Ctrl-C while files are moved into place: finish the package, then stop.
mod stop {
    use std::sync::atomic::{AtomicBool, Ordering};

    static ASKED: AtomicBool = AtomicBool::new(false);

    unsafe extern "C" {
        fn signal(sig: i32, handler: usize) -> usize;
    }

    extern "C" fn note(_: i32) {
        ASKED.store(true, Ordering::Relaxed);
    }

    pub fn catch() {
        for sig in [1, 2, 15] {
            // SAFETY: SIGHUP, SIGINT, SIGTERM; the handler only sets an atomic.
            unsafe { signal(sig, note as extern "C" fn(i32) as usize) };
        }
    }

    /// Ctrl+C ends the program again, as at a question.
    pub fn release() {
        for sig in [1, 2, 15] {
            // SAFETY: 0 is SIG_DFL.
            unsafe { signal(sig, 0) };
        }
    }

    pub fn asked() -> bool {
        ASKED.load(Ordering::Relaxed)
    }
}

/// After the files changed: the caches, and all of it on the disk. The
/// packages whose last script failed.
fn finish(root: &Path, owners: &Owners, scripts: &Scripts) -> Vec<String> {
    if owners.libs_changed {
        ldconfig(root);
    }
    let (notes, failed) = scripts.finish(root);
    for note in notes {
        say!("note: {note}");
    }
    sync_disks(root);
    failed
}

fn sync_disks(root: &Path) {
    unsafe extern "C" {
        fn syncfs(fd: i32) -> i32;
    }
    // Not `sync`: it waits for every disk, also for a copy to a slow USB stick.
    let mut done = HashSet::new();
    for dir in ["", "usr", "etc", "var", "opt", "boot", "boot/efi", "efi"] {
        let Ok(dir) = fs::File::open(root.join(dir)) else { continue };
        if dir.metadata().is_ok_and(|m| done.insert(m.dev())) {
            // SAFETY: an open file.
            unsafe { syncfs(dir.as_raw_fd()) };
        }
    }
}

fn scripts(o: &Opts) -> Scripts {
    if o.no_scripts { Scripts::none() } else { Scripts::detect() }
}

/// Checks the signature (with `keys`) and the name of a package.
fn genuine(keys: Option<&Keyring>, j: &Job) -> Result<(), String> {
    keys.map_or(Ok(()), |k| verify_gpkg(&j.dest, k))?;
    let meta = read_metadata(&j.dest).map_err(|e| format!("cannot be read: {e}"))?;
    merge::named(&meta, &j.pkg.cpv).map(|_| ()).map_err(|e| e.to_string())
}

fn ldconfig(root: &Path) {
    for c in ["sbin/ldconfig", "usr/sbin/ldconfig", "usr/bin/ldconfig"] {
        if root.join(c).exists() {
            let mut cmd = yoi2::scripts::command(&root.join(c), root);
            if root != Path::new("/") {
                cmd.arg("-r").arg(root);
            }
            if !cmd.status().is_ok_and(|s| s.success()) {
                eprintln!("warning: ldconfig failed");
            }
            return;
        }
    }
}

/// Installed packages named by a word: `foo`, `cat/foo`, `cat/foo:slot`.
fn installed_matches(inst: &[Installed], word: &str) -> Result<Vec<usize>, String> {
    let ids = 0..inst.len();
    let mut found: Vec<usize> = if word.contains('/') {
        let a = Atom::parse(word)?;
        ids.filter(|&i| a.matches(&inst[i].pkg.candidate())).collect()
    } else {
        ids.filter(|&i| inst[i].pkg.cpv().name == word).collect()
    };
    let cps: BTreeSet<&str> = found.iter().map(|&i| cp_of(&inst[i].pkg.cpv)).collect();
    let cps = main_ones(cps.into_iter().collect());
    found.retain(|&i| cps.contains(&cp_of(&inst[i].pkg.cpv)));
    match cps.len() {
        0 => {
            let names = inst.iter().map(|i| i.pkg.cpv().name.as_str());
            let near = yoi2::index::nearest(word.rsplit('/').next().unwrap_or(word), names);
            let hint = if near.is_empty() { String::new() } else { format!(". Did you mean {}?", near.join(", ")) };
            Err(format!("{word} is not installed{hint}"))
        }
        1 => Ok(found),
        _ => Err(format!(
            "{word} is ambiguous: {}",
            cps.join(", ")
        )),
    }
}

fn matching(inst: &[Installed], atoms: &[Atom]) -> HashSet<usize> {
    (0..inst.len()).filter(|&i| atoms.iter().any(|a| a.matches(&inst[i].pkg.candidate()))).collect()
}

/// The installed package that answers each atom: the best version only, so
/// that old kernels and other old slots are not kept for ever.
fn best_matching(inst: &[Installed], atoms: &[Atom]) -> HashSet<usize> {
    let ids = |a: &Atom| (0..inst.len()).filter(|&i| a.matches(&inst[i].pkg.candidate())).max_by_key(|&i| &inst[i].pkg.cpv().version);
    atoms.iter().filter_map(ids).collect()
}

fn remove(o: &Opts) -> Result<(), String> {
    if o.args.is_empty() && !o.unneeded {
        return Err("remove what? (yoi remove NAME...)".into());
    }
    let inst = installed(o)?;
    let (sets, names): (Vec<&String>, Vec<&String>) = o.args.iter().partition(|w| w.starts_with('@'));
    let mut doomed: BTreeSet<usize> = BTreeSet::new();
    for w in names {
        doomed.extend(installed_matches(inst, w)?);
    }
    if !o.force {
        let system = matching(inst, &world::system(&o.root).map_err(|e| e.to_string())?);
        if let Some(&i) = doomed.iter().find(|i| system.contains(i)) {
            return Err(format!("{} is part of the base system (--force to remove anyway)", inst[i].pkg.cpv));
        }
    }
    if o.unneeded || !sets.is_empty() {
        let members: Vec<String> = sets.iter().map(|s| s.to_string()).collect();
        let members = yoi2::sets::expand(&o.root, &members)?
            .iter()
            .map(|w| Atom::parse(w))
            .collect::<Result<Vec<Atom>, String>>()?;
        let members = matching(inst, &members);
        // What may go: everything, or only these packages and what they need.
        let mut extra: HashSet<usize> = if o.args.is_empty() { (0..inst.len()).collect() } else { members.clone() };
        if o.unneeded && !o.args.is_empty() {
            extra.extend(resolve::reach(inst, members.into_iter().chain(doomed.iter().copied()))?);
        }
        // Every other package stays with what it needs, asked for or not.
        let mut keep = best_matching(inst, &roots_without(o, &sets)?);
        keep.extend(kernels::sort(&o.root, inst).0);
        keep.extend(databases(o, inst));
        keep.extend((0..inst.len()).filter(|i| !extra.contains(i)));
        keep.retain(|i| !doomed.contains(i));
        let needed = resolve::needed(inst, keep, &doomed)?;
        doomed.extend(extra.into_iter().filter(|i| !needed.contains(i)));
    }
    if !o.force {
        let broken = resolve::broken_without(inst, &doomed.iter().copied().collect());
        if !broken.is_empty() {
            return Err(format!(
                "other packages need what you remove (--force to remove anyway):\n       {}",
                broken.iter().map(|(user, what)| format!("{user} needs {what}")).collect::<Vec<_>>().join("\n       ")
            ));
        }
    }
    if !doomed.is_empty() {
        say!("\nPackages to remove ({}):", doomed.len());
        for &i in &doomed {
            say!("  {}", inst[i].pkg.cpv);
        }
    } else {
        say!("nothing to remove");
    }
    if o.dry_run || (!doomed.is_empty() && !confirm(o, "\nRemove them?")?) {
        return Ok(());
    }
    let scripts = scripts(o);
    scripts.prepare(&o.root, doomed.iter().map(|&i| inst[i].pkg.defined_phases.as_str()), &["prerm", "postrm"]);
    let contents = doomed.iter().map(|&i| inst[i].contents()).collect::<io::Result<Vec<_>>>().map_err(|e| e.to_string())?;
    let names = contents.iter().flatten().filter_map(|e| e.path().rsplit('/').next()).collect();
    let mut owners = Owners::load_named(&o.root, inst, Some(&names)).map_err(|e| e.to_string())?;
    stop::catch();
    let mut gone = HashSet::new();
    let result = resolve::users_first(inst, &doomed).into_iter().try_for_each(|i| {
        if stop::asked() {
            return Err(format!("stopped: {} of {} packages removed", gone.len(), doomed.len()));
        }
        bar::step("removing", gone.len() + 1, doomed.len(), &inst[i].pkg.cpv);
        remove_one(o, &inst[i], &mut owners, &scripts)?;
        gone.insert(i);
        Ok(())
    });
    // Forget the user's wish for a package once no installed version answers it.
    let had = |a: &Atom, left: bool| {
        inst.iter().enumerate().any(|(i, p)| left != gone.contains(&i) && a.matches(&p.pkg.candidate()))
    };
    world::edit(&o.root, world::WORLD, &[], &|l| Atom::parse(l).is_ok_and(|a| had(&a, false) && !had(&a, true)))
        .map_err(|e| e.to_string())?;
    if result.is_ok() {
        world::edit(&o.root, world::WORLD_SETS, &[], &|l| sets.iter().any(|s| *s == l)).map_err(|e| e.to_string())?;
        // Another set may gain one of them later.
        if !sets.is_empty() && let Ok(left) = set_members(o) {
            world::edit(&o.root, world::OFFERED, &[], &|l| !left.iter().any(|m| m == l)).map_err(|e| e.to_string())?;
        }
    }
    clean_boot(o, inst.iter().enumerate().filter(|(i, _)| !gone.contains(i)).map(|(_, p)| p));
    finish(&o.root, &owners, &scripts);
    result
}

/// What must stay, as if the user had not installed `sets`.
fn roots_without(o: &Opts, sets: &[&String]) -> Result<Vec<Atom>, String> {
    let mut words = world::lines(&o.root, world::WORLD_SETS).map_err(|e| e.to_string())?;
    if let Some(s) = sets.iter().find(|s| !words.contains(s.as_str())) {
        return Err(format!("{s} was not installed as a set"));
    }
    words.retain(|w| !sets.contains(&w));
    world::roots(&o.root, words)
}

fn unneeded(o: &Opts) -> Result<(), String> {
    let inst = installed(o)?;
    for i in not_needed(o, inst)? {
        say!("{}", inst[i].pkg.cpv);
    }
    Ok(())
}

/// The PostgreSQL servers whose data is still there: a newer version cannot
/// read it. shortcut: not seen when DATA_DIR of /etc/conf.d puts it elsewhere.
fn databases(o: &Opts, inst: &[Installed]) -> Vec<usize> {
    let data = |slot: &str| o.root.join("var/lib/postgresql").join(slot).join("data").is_dir();
    (0..inst.len()).filter(|&i| cp_of(&inst[i].pkg.cpv) == "dev-db/postgresql" && data(inst[i].pkg.slot_name())).collect()
}

fn not_needed(o: &Opts, inst: &[Installed]) -> Result<Vec<usize>, String> {
    let mut keep = best_matching(inst, &roots_without(o, &[])?);
    keep.extend(kernels::sort(&o.root, inst).0);
    keep.extend(databases(o, inst));
    let needed = resolve::needed(inst, keep, &BTreeSet::new())?;
    Ok((0..inst.len()).filter(|i| !needed.contains(i)).collect())
}

fn hold(o: &Opts) -> Result<(), String> {
    let inst = installed(o)?;
    let mut add = Vec::new();
    for w in &o.args {
        let found = installed_matches(inst, w)?;
        add.extend(found.iter().map(|&i| cp_of(&inst[i].pkg.cpv).to_string()));
    }
    world::edit(&o.root, world::HOLD, &add, &|_| false).map_err(|e| e.to_string())?;
    for h in world::lines(&o.root, world::HOLD).map_err(|e| e.to_string())? {
        say!("{h}");
    }
    Ok(())
}

fn unhold(o: &Opts) -> Result<(), String> {
    let held = held(o)?;
    let is = |line: &str, w: &str| line == w || line.rsplit('/').next() == Some(w);
    if let Some(w) = o.args.iter().find(|w| !held.iter().any(|h| is(h, w))) {
        return Err(format!("{w} is not held"));
    }
    world::edit(&o.root, world::HOLD, &[], &|l| o.args.iter().any(|w| is(l, w))).map_err(|e| e.to_string())
}

fn clean(o: &Opts) -> Result<(), String> {
    let dir = cache_dir(o).join("pkgs");
    if o.dry_run {
        let size: u64 = fs::read_dir(&dir).into_iter().flatten().flatten().filter_map(|e| Some(e.metadata().ok()?.len())).sum();
        say!("{} in {}", mib(size), dir.display());
        return Ok(());
    }
    let _ = fs::remove_dir_all(merge::stage_root(&o.root)); // of a run cut short
    // Not the size of the files: a snapshot can still hold them.
    sync_disks(&o.root);
    let before = snapshot::free(&cache_dir(o))?;
    match fs::remove_dir_all(&dir) {
        Err(e) if e.kind() != io::ErrorKind::NotFound => return Err(format!("{}: {e}", dir.display())),
        _ => {}
    }
    if o.root == Path::new("/") && snapshot::running().is_some() {
        let store = Store::open()?;
        store.drop_downloads();
        let old = store.list().len().saturating_sub(1);
        let s = if old == 1 { "" } else { "s" };
        // Not with --yes, which only meant the downloads so far; no answer is a no.
        if old > 0 && !o.yes && confirm(o, &format!("Also delete the {old} oldest version{s} of the system (the newest one stays)?")).unwrap_or(false) {
            let spare = Unfinished::read(&o.root).ok().flatten().and_then(|u| u.version);
            store.keep_newest(spare)?;
        }
    }
    sync_disks(&o.root);
    let freed = snapshot::free(&cache_dir(o))?.saturating_sub(before);
    say!("the downloaded packages are deleted: {} freed", mib(freed));
    Ok(())
}

fn files(o: &Opts) -> Result<(), String> {
    let [word] = o.args.as_slice() else {
        return Err("files needs one name".into());
    };
    let inst = installed(o)?;
    for i in installed_matches(inst, word)? {
        for e in inst[i].contents().map_err(|e| e.to_string())? {
            if !matches!(e, vdb::Entry::Dir(_)) {
                say!("{}", e.path());
            }
        }
    }
    Ok(())
}

fn configure(o: &Opts) -> Result<(), String> {
    let [word] = o.args.as_slice() else {
        return Err("configure needs one name".into());
    };
    let inst = installed(o)?;
    // The messages of packages name themselves with their version.
    let exact = inst.iter().position(|i| i.pkg.cpv == word.trim_start_matches('='));
    let mut found = exact.map_or_else(|| installed_matches(inst, word), |i| Ok(vec![i]))?;
    found.retain(|&i| yoi2::scripts::defines(&inst[i].dir, "config"));
    match found.as_slice() {
        [] => Err(format!("{word} has no setup of its own: nothing to do")),
        [i] => Scripts::detect().configure(&o.root, &inst[*i].dir),
        _ => {
            let names: Vec<String> = found.iter().map(|&i| format!("{}:{}", cp_of(&inst[i].pkg.cpv), inst[i].pkg.slot_name())).collect();
            Err(format!("which one? {}", names.join(", ")))
        }
    }
}

fn owner(o: &Opts) -> Result<(), String> {
    if o.args.is_empty() {
        return Err("owner of what? (yoi owner FILE...)".into());
    }
    let inst = vdb::names(&o.root).and_then(|names| vdb::read(&o.root, &names, &[]));
    let names = o.args.iter().map(|w| w.rsplit('/').next().unwrap_or(w)).collect();
    let owners = inst.and_then(|inst| Owners::load_named(&o.root, &inst, Some(&names))).map_err(|e| e.to_string())?;
    let mut real = merge::Real::new(&o.root);
    let mut unknown = Vec::new();
    for w in &o.args {
        // A bare word is a command.
        let paths = if w.contains('/') {
            let p = std::path::absolute(w).map_err(|e| e.to_string())?;
            vec![p.to_string_lossy().into_owned()]
        } else {
            ["/usr/bin", "/usr/sbin", "/bin", "/sbin"].iter().map(|d| format!("{d}/{w}")).collect()
        };
        match paths.iter().find_map(|p| Some((p, owners.owner(&real.file(p))?))) {
            Some((p, cpv)) => say!("{p} is from {cpv}"),
            None => unknown.push(w.as_str()),
        }
    }
    if unknown.is_empty() { Ok(()) } else { Err(format!("no installed package has {}", unknown.join(", "))) }
}

/// Made again on every system by install scripts, though a package has them.
/// The last one: the files that depmod writes (`/lib/modules/VERSION/modules.dep`).
const CACHES: [&str; 6] =
    ["/gschemas.compiled", "/giomodule.cache", "/loaders.cache", "/immodules.cache", "/package.cache", "/modules."];

/// Empty in their package, and gone from a healthy system: no schemas, or no
/// unified kernel image.
const PLACEHOLDERS: [&str; 3] = ["/gschemas.compiled", "/arch/x86/boot/initrd", "/arch/x86/boot/uki.efi"];

fn is_cache(path: &str, cache: &str) -> bool {
    path.ends_with(cache) || cache.ends_with('.') && path.contains("/lib/modules/") && path.contains(cache)
}

fn is_placeholder(e: &vdb::Entry) -> bool {
    matches!(e, vdb::Entry::Obj { path, md5, .. }
        if md5 == "d41d8cd98f00b204e9800998ecf8427e" && PLACEHOLDERS.iter().any(|p| path.ends_with(p)))
}

fn check(o: &Opts) -> Result<(), String> {
    let inst = installed(o)?;
    let mut list: Vec<usize> = Vec::new();
    for w in &o.args {
        list.extend(installed_matches(inst, w)?);
    }
    if o.args.is_empty() {
        list.extend(0..inst.len());
    }
    // An empty list of packages: only the rules on configuration files.
    let rules = Owners::load(&o.root, &[]).map_err(|e| e.to_string())?;
    let next = AtomicUsize::new(0);
    let (bad, unread) = (Mutex::new(BTreeSet::new()), AtomicUsize::new(0));
    std::thread::scope(|s| {
        for _ in 0..std::thread::available_parallelism().map_or(2, |n| n.get()) {
            s.spawn(|| {
                let mut real = merge::Real::new(&o.root);
                while let Some(&i) = list.get(next.fetch_add(1, Ordering::Relaxed)) {
                    let cpv = &inst[i].pkg.cpv;
                    // Never empty but after a power cut, as its other files then.
                    if fs::metadata(inst[i].dir.join("SLOT")).map_or(true, |m| m.len() == 0) {
                        bad.lock().unwrap().insert(format!("{cpv}: file list: lost in a power cut or by a disk error"));
                    } else if inst[i].is_damaged() || inst[i].contents_damaged().unwrap_or(false) {
                        bad.lock().unwrap().insert(format!("{cpv}: file list: its entry in /var/db/pkg is damaged"));
                    }
                    let entries = inst[i].contents().unwrap_or_else(|e| {
                        bad.lock().unwrap().insert(format!("{cpv}: file list: {e}"));
                        Vec::new()
                    });
                    for e in entries.iter().filter(|e| !matches!(e, vdb::Entry::Dir(_))) {
                        let file = o.root.join(real.file(e.path()).trim_start_matches('/'));
                        let state = match merge::same(e, &file) {
                            Ok(true) => continue,
                            Ok(false) if rules.protected(e.path()) => continue,
                            Ok(false) if fs::symlink_metadata(&file).is_err() && is_placeholder(e) => continue,
                            Ok(false) if fs::symlink_metadata(&file).is_err() => "missing".to_string(),
                            Ok(false) if CACHES.iter().any(|c| is_cache(e.path(), c)) => continue,
                            Ok(false) => "changed".to_string(),
                            Err(e) if e.kind() == io::ErrorKind::PermissionDenied && !yoi2::gpkg::is_root() => {
                                unread.fetch_add(1, Ordering::Relaxed);
                                continue;
                            }
                            Err(e) => e.to_string(),
                        };
                        bad.lock().unwrap().insert(format!("{cpv}: {}: {state}", e.path()));
                    }
                }
            });
        }
    });
    let bad = bad.into_inner().unwrap();
    for b in &bad {
        say!("{b}");
    }
    let unread = unread.into_inner();
    if unread > 0 {
        say!("{} packages checked; {unread} files can only be read by root: sudo yoi check", list.len());
    }
    if bad.is_empty() {
        if unread == 0 {
            say!("{} packages checked, all files are right", list.len());
        }
        Ok(())
    } else {
        Err(format!("{} files are not as installed (sudo yoi --reinstall install NAME repairs a package)", bad.len()))
    }
}

fn search(o: &Opts) -> Result<(), String> {
    if o.args.is_empty() {
        return Err("search needs a word".into());
    }
    let idx = load_index(o)?;
    let names = vdb::names(&o.root).map_err(|e| format!("installed packages: {e}"))?;
    let inst: HashSet<&str> = names.iter().map(|cpv| cp_of(cpv)).collect();
    let mut out = io::BufWriter::new(io::stdout().lock());
    let mut found = idx.search(&o.args);
    let moved = moved(o, idx)?;
    found.retain(|p| !moved.iter().any(|(old, _)| old == cp_of(&p.cpv)));
    if found.is_empty() {
        return Err(format!("no package has {} in its name or description", o.args.join(" and ")));
    }
    for p in found {
        let cp = cp_of(&p.cpv);
        let mark = if inst.contains(cp) { " [installed]" } else { "" };
        let _ = writeln!(out, "{cp} {}{mark}", p.cpv().version);
        if !p.desc.is_empty() {
            let _ = writeln!(out, "    {}", p.desc);
        }
    }
    Ok(())
}

fn info(o: &Opts) -> Result<(), String> {
    let [word] = o.args.as_slice() else {
        return Err("info needs one name".into());
    };
    let idx = load_index(o)?;
    let inst = installed(o)?;
    let here = installed_matches(inst, word).unwrap_or_default();
    // The repository's version; the installed one of a package it dropped.
    let p = match Resolver::new(idx, inst).target_atom(word) {
        Ok(a) => idx.versions(&a.cp()).find(|p| a.matches(&p.candidate())).ok_or(format!("{word}: no such version"))?,
        Err(e) => &inst[*here.last().ok_or(e)?].pkg,
    };
    let cp = cp_of(&p.cpv);
    say!("Name        : {cp}");
    say!("Version     : {}", p.cpv().version);
    say!("Description : {}", p.desc);
    say!("Slot        : {}", p.slot_name());
    say!("License     : {}", p.license);
    say!("USE         : {}", p.use_flags);
    say!("Depends on  : {}", p.rdepend);
    say!("Download    : {}", mib(p.size));
    let here: Vec<usize> = (0..inst.len()).filter(|&i| cp_of(&inst[i].pkg.cpv) == cp).collect();
    let versions: Vec<String> = here.iter().map(|&i| inst[i].pkg.cpv().version.to_string()).collect();
    say!("Installed   : {}", if here.is_empty() { "no".into() } else { versions.join(" ") });
    if !here.is_empty() {
        let users: BTreeSet<String> = resolve::broken_without(inst, &here.into_iter().collect())
            .iter()
            .map(|(user, _)| cp_of(user).to_string())
            .collect();
        say!("Needed by   : {}", if users.is_empty() { "nothing".into() } else { users.into_iter().collect::<Vec<_>>().join(" ") });
    }
    Ok(())
}

fn list(o: &Opts) -> Result<(), String> {
    let names = vdb::names(&o.root).map_err(|e| format!("installed packages: {e}"))?;
    let mut out = io::BufWriter::new(io::stdout().lock());
    for cpv in &names {
        let version = yoi2::version::Cpv::parse(cpv).map(|c| c.version.to_string()).unwrap_or_default();
        let _ = writeln!(out, "{} {version}", cp_of(cpv));
    }
    drop(out);
    // For a person only: a script gets the packages and nothing else.
    if io::stdout().is_terminal() {
        say!("\n{} packages installed", names.len());
        // Root can ask for today's list; else, or without network, the saved one.
        let (idx, when) = match lock(o).and_then(|_lock| refresh(o)) {
            Ok(idx) => (Ok(idx), ""),
            Err(_) => (load_index(o), " (at the last refresh; now: sudo yoi list)"),
        };
        match idx {
            Ok(idx) => say!("{} packages on GitHub{when}", idx.pkgs.len()),
            Err(e) => say!("packages on GitHub: {e}"),
        }
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    /// Every command and option of the help is in the man page and the completions.
    #[test]
    fn man_page_and_completions_are_complete() {
        let man = include_str!("../yoi.8").replace('\\', "");
        for line in super::USAGE.lines().filter(|l| l.starts_with("  ") && !l.starts_with("   ")) {
            let word = line.split_whitespace().next().unwrap();
            assert!(man.contains(word), "{word}: not in yoi.8");
            for (name, text) in [
                ("bash", include_str!("../completions/yoi.bash")),
                ("zsh", include_str!("../completions/_yoi")),
                ("fish", include_str!("../completions/yoi.fish")),
            ] {
                assert!(text.contains(word.trim_start_matches("--")), "{word}: not in the completion of {name}");
            }
        }
    }
}
