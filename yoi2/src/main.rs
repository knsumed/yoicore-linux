// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! `yoi`: install, remove, update and search binary packages (C50).

use std::collections::HashMap;
use std::fs;
use std::sync::atomic::{AtomicBool, AtomicUsize, Ordering};
use std::sync::{mpsc, Condvar, Mutex};
use std::io::{self, BufRead, Write};
use std::path::{Path, PathBuf};
use std::process::ExitCode;
use std::time::Instant;
use yoi2::atom::{Atom, Blocker, Dep};
use yoi2::fetch::{self, Client, Job};
use yoi2::index::{cp_of, Index};
use yoi2::merge::{self, Owners};
use yoi2::resolve::{Plan, Resolver};
use yoi2::scripts::Scripts;
use yoi2::vdb::{self, Installed};
use yoi2::verify::{verify_gpkg, Keyring};

const USAGE: &str = "usage: yoi [options] <command> [names...]

commands:
  update            download the package list, then update every package
  install NAME...   install packages and what they need (@set: a whole set)
  remove NAME...    remove packages
  search WORD...    find packages by name or description
  info NAME         show a package
  list              list installed packages
  refresh           only download the package list

options:
  --root DIR        work on the system mounted at DIR (default /)
  --yes             do not ask for confirmation
  --dry-run         show what would be done, change nothing
  --reinstall       install again packages that are up to date
  --force           remove even if other packages need it
  --jobs N          parallel downloads (default 8)
  --unverified      do not check package signatures
  --no-scripts      do not run package install scripts
  --time            print how long the command took";

struct Opts {
    root: PathBuf,
    yes: bool,
    dry_run: bool,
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
        reinstall: false,
        force: false,
        jobs: 8,
        unverified: false,
        no_scripts: false,
        time: false,
        command: String::new(),
        args: Vec::new(),
    };
    let mut it = std::env::args().skip(1);
    while let Some(a) = it.next() {
        match a.as_str() {
            "--root" => o.root = it.next().ok_or("--root needs a directory")?.into(),
            "--yes" | "-y" => o.yes = true,
            "--dry-run" => o.dry_run = true,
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
            "-h" | "--help" | "help" => return Err(USAGE.into()),
            "--version" => return Err(format!("yoi {}", env!("CARGO_PKG_VERSION"))),
            s if s.starts_with('-') => return Err(format!("unknown option {s}\n\n{USAGE}")),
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
            println!("{msg}");
            return ExitCode::from(if msg.starts_with("usage") || msg.starts_with("yoi ") { 0 } else { 2 });
        }
    };
    let start = Instant::now();
    let r = run(&o);
    if o.time {
        eprintln!("yoi {}: {:.3} s", o.command, start.elapsed().as_secs_f64());
    }
    match r {
        Ok(()) => ExitCode::SUCCESS,
        Err(msg) => {
            eprintln!("error: {msg}");
            ExitCode::FAILURE
        }
    }
}

fn cache_dir(o: &Opts) -> PathBuf {
    o.root.join("var/cache/yoi")
}

fn run(o: &Opts) -> Result<(), String> {
    match o.command.as_str() {
        "refresh" => refresh(o).map(|_| ()),
        "update" => {
            refresh(o)?;
            update(o)
        }
        "install" => install(o),
        "remove" => remove(o),
        "search" => search(o),
        "info" => info(o),
        "list" => list(o),
        c => Err(format!("unknown command '{c}' (see yoi --help)")),
    }
}

fn lock(o: &Opts) -> Result<fs::File, String> {
    let dir = cache_dir(o);
    fs::create_dir_all(&dir).map_err(|e| format!("{}: {e}", dir.display()))?;
    let f = fs::File::create(dir.join(".lock")).map_err(|e| e.to_string())?;
    f.try_lock().map_err(|_| "another yoi is running".to_string())?;
    Ok(f)
}

fn repos(o: &Opts) -> Result<Vec<fetch::Repo>, String> {
    let repos = fetch::binrepos(&o.root).map_err(|e| e.to_string())?;
    if repos.is_empty() {
        return Err("no binhost in /etc/portage/binrepos.conf".to_string());
    }
    Ok(repos)
}

/// Downloads every binhost's Packages (in parallel: the binhost is split over
/// several releases, C54) and merges them; each package keeps its binhost URI.
fn refresh(o: &Opts) -> Result<Index, String> {
    let _l = lock(o)?;
    let repos = repos(o)?;
    let dir = cache_dir(o);
    println!(":: downloading the package list from {} binhost(s)", repos.len());
    let texts: Vec<Result<String, String>> = std::thread::scope(|s| {
        let handles: Vec<_> = repos
            .iter()
            .enumerate()
            .map(|(i, r)| {
                let raw = dir.join(if i == 0 { "Packages".to_string() } else { format!("Packages-{i}") });
                s.spawn(move || {
                    Client::new()
                        .download(&format!("{}/Packages", r.uri), &raw)
                        .map_err(|e| format!("package list of {}: {e}", r.uri))?;
                    fs::read_to_string(&raw).map_err(|e| e.to_string())
                })
            })
            .collect();
        handles.into_iter().map(|h| h.join().unwrap_or_else(|_| Err("download thread panicked".into()))).collect()
    });
    let mut header = Vec::new();
    let mut pkgs = Vec::new();
    for (r, text) in repos.iter().zip(texts) {
        let part = Index::parse_packages(&text?)?;
        if header.is_empty() {
            header = part.header;
        }
        pkgs.extend(part.pkgs.into_iter().map(|mut p| {
            p.base = r.uri.clone();
            p
        }));
    }
    let idx = Index::from_parts(header, pkgs);
    idx.write_cache(&dir.join("index.bin")).map_err(|e| e.to_string())?;
    println!("   {} packages", idx.pkgs.len());
    Ok(idx)
}

fn load_index(o: &Opts) -> Result<Index, String> {
    let path = cache_dir(o).join("index.bin");
    Index::read_cache(&path).map_err(|e| match e.kind() {
        io::ErrorKind::NotFound => "no package list yet: run `yoi refresh` or `yoi update`".into(),
        _ => format!("{}: {e}", path.display()),
    })
}

fn installed(o: &Opts) -> Result<Vec<Installed>, String> {
    vdb::read_all(&o.root).map_err(|e| format!("installed packages: {e}"))
}

fn confirm(o: &Opts, question: &str) -> bool {
    if o.yes {
        return true;
    }
    print!("{question} [Y/n] ");
    let _ = io::stdout().flush();
    let mut line = String::new();
    if io::stdin().lock().read_line(&mut line).is_err() {
        return false;
    }
    matches!(line.trim().to_lowercase().as_str(), "" | "y" | "yes")
}

fn mib(n: u64) -> String {
    format!("{:.1} MiB", n as f64 / 1048576.0)
}

fn install(o: &Opts) -> Result<(), String> {
    if o.args.is_empty() {
        return Err("install what? (yoi install NAME...)".into());
    }
    let idx = load_index(o)?;
    let inst = installed(o)?;
    let mut r = Resolver::new(&idx, &inst);
    r.reinstall = o.reinstall;
    let mut words = yoi2::sets::expand(&o.root, &o.args)?;
    // Installed from the system image but not on the binhost (the base
    // system): nothing to do for it.
    words.retain(|w| {
        let Ok(a) = Atom::parse(w) else { return true };
        let kept = !w.contains('/')
            || idx.contains_cp(&a.cp())
            || !inst.iter().any(|i| a.matches(&i.pkg.candidate()));
        if !kept {
            println!("{w} is installed (not in the package list)");
        }
        kept
    });
    let targets = words
        .iter()
        .map(|w| r.target_atom(w))
        .collect::<Result<Vec<Atom>, String>>()?;
    let plan = r.install(&targets).map_err(|e| e.join("\n       "))?;
    for p in &plan.up_to_date {
        println!("{p} is up to date");
    }
    apply(o, &idx, &inst, &plan)
}

fn update(o: &Opts) -> Result<(), String> {
    let idx = load_index(o)?;
    let inst = installed(o)?;
    let plan = Resolver::new(&idx, &inst).update_all().map_err(|e| e.join("\n       "))?;
    for w in &plan.warnings {
        println!("note: {w}");
    }
    if plan.steps.is_empty() {
        println!("everything is up to date");
        return Ok(());
    }
    apply(o, &idx, &inst, &plan)
}

fn apply(o: &Opts, idx: &Index, inst: &[Installed], plan: &Plan) -> Result<(), String> {
    if plan.steps.is_empty() {
        return Ok(());
    }
    let size: u64 = plan.steps.iter().map(|s| idx.pkgs[s.pkg].size).sum();
    println!("\nPackages ({}):", plan.steps.len());
    for s in &plan.steps {
        let p = &idx.pkgs[s.pkg];
        match s.replaces {
            Some(j) => println!("  {}  (was {})", p.cpv, inst[j].pkg.cpv().version),
            None => println!("  {}", p.cpv),
        }
    }
    println!("\nDownload size: {}", mib(size));
    if o.dry_run || !confirm(o, "\nProceed?") {
        return Ok(());
    }
    let verify = repos(o)?.iter().any(|r| r.verify_signature);
    let keys = if verify && !o.unverified {
        let path = std::env::var_os("YOI_KEYRING")
            .map(PathBuf::from)
            .unwrap_or_else(|| o.root.join("usr/share/openpgp-keys/yoicore.asc"));
        Some(Keyring::load(&path).map_err(|e| {
            format!("{e}\n       the binhost requires signed packages: install sec-keys/openpgp-keys-yoicore")
        })?)
    } else {
        None
    };
    let _l = lock(o)?;
    let cache = cache_dir(o).join("pkgs");
    let jobs: Vec<Job> = plan
        .steps
        .iter()
        .map(|s| {
            let p = &idx.pkgs[s.pkg];
            Job { pkg: p, url: format!("{}/{}", p.base, p.path), dest: cache.join(&p.path) }
        })
        .collect();
    println!(":: downloading");
    let errors = fetch::fetch_all(&Client::new(), &jobs, o.jobs, false);
    if !errors.is_empty() {
        return Err(errors.join("\n       "));
    }
    match &keys {
        Some(k) => {
            println!(":: checking signatures");
            let paths: Vec<&Path> = jobs.iter().map(|j| j.dest.as_path()).collect();
            let errors = verify_all(k, &paths, o.jobs);
            if !errors.is_empty() {
                return Err(format!("nothing installed:\n       {}", errors.join("\n       ")));
            }
        }
        None => println!(":: signatures not checked (checksums from the package list only)"),
    }
    let mut owners = Owners::load(inst).map_err(|e| e.to_string())?;
    let scripts = scripts(o);
    let n = plan.steps.len();
    let cpv = |k: usize| idx.pkgs[plan.steps[k].pkg].cpv.as_str();
    // Packages are unpacked ahead, in parallel (bounded), and merged in order.
    let workers = std::thread::available_parallelism().map_or(2, |w| w.get());
    let ahead = 2 * workers;
    let (next, merged, stop) = (AtomicUsize::new(0), AtomicUsize::new(0), AtomicBool::new(false));
    let gate = (Mutex::new(()), Condvar::new());
    let wake = || {
        let _g = gate.0.lock().unwrap();
        gate.1.notify_all();
    };
    let result = std::thread::scope(|sc| {
        let (tx, rx) = mpsc::channel::<(usize, Result<(), String>)>();
        for _ in 0..workers.min(n) {
            let tx = tx.clone();
            let (next, merged, stop, gate, jobs) = (&next, &merged, &stop, &gate, &jobs);
            sc.spawn(move || loop {
                let k = next.fetch_add(1, Ordering::Relaxed);
                if k >= n {
                    break;
                }
                let mut g = gate.0.lock().unwrap();
                while k >= merged.load(Ordering::Acquire) + ahead && !stop.load(Ordering::Acquire) {
                    g = gate.1.wait(g).unwrap();
                }
                drop(g);
                if stop.load(Ordering::Acquire) {
                    break;
                }
                let r = merge::unpack(&o.root, &jobs[k].dest, cpv(k)).map_err(|e| format!("{}: {e}", cpv(k)));
                let _ = tx.send((k, r));
            });
        }
        drop(tx);
        let mut ready = HashMap::new();
        let result = (|| {
            for (k, (s, job)) in plan.steps.iter().zip(&jobs).enumerate() {
                let r = loop {
                    if let Some(r) = ready.remove(&k) {
                        break r;
                    }
                    let (i, r) = rx.recv().map_err(|_| format!("{}: not unpacked", cpv(k)))?;
                    ready.insert(i, r);
                };
                r?;
                println!("({}/{n}) installing {}", k + 1, cpv(k));
                let old = s.replaces.map(|j| &inst[j]);
                let notes = merge::install(&o.root, &job.dest, &idx.pkgs[s.pkg], old, &mut owners, &scripts, true)
                    .map_err(|e| e.to_string())?;
                for note in notes {
                    println!("  note: {note}");
                }
                merged.fetch_add(1, Ordering::Release);
                wake();
            }
            Ok::<(), String>(())
        })();
        if result.is_err() {
            stop.store(true, Ordering::Release);
            wake();
        }
        result
    });
    if result.is_err() {
        for k in 0..n {
            let _ = fs::remove_dir_all(merge::stage_dir(&o.root, cpv(k)));
        }
    }
    ldconfig(&o.root);
    result
}

fn scripts(o: &Opts) -> Scripts {
    if o.no_scripts { Scripts::none() } else { Scripts::detect() }
}

/// Checks every package, `jobs` at a time; returns the failures.
fn verify_all(keys: &Keyring, paths: &[&Path], jobs: usize) -> Vec<String> {
    let next = std::sync::atomic::AtomicUsize::new(0);
    let errors = std::sync::Mutex::new(Vec::new());
    std::thread::scope(|s| {
        for _ in 0..jobs.min(paths.len()).max(1) {
            s.spawn(|| {
                while let Some(p) = paths.get(next.fetch_add(1, std::sync::atomic::Ordering::Relaxed)) {
                    if let Err(e) = verify_gpkg(p, keys) {
                        errors.lock().unwrap().push(e);
                    }
                }
            });
        }
    });
    errors.into_inner().unwrap()
}

fn ldconfig(root: &Path) {
    for c in ["sbin/ldconfig", "usr/sbin/ldconfig", "usr/bin/ldconfig"] {
        if root.join(c).exists() {
            let mut cmd = std::process::Command::new(root.join(c));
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

/// Installed packages named by the words: `foo`, `cat/foo`, `cat/foo:slot`.
fn installed_matches<'a>(inst: &'a [Installed], word: &str) -> Result<Vec<&'a Installed>, String> {
    let found: Vec<&Installed> = if word.contains('/') {
        let a = Atom::parse(word)?;
        inst.iter().filter(|i| a.matches(&i.pkg.candidate())).collect()
    } else {
        inst.iter().filter(|i| i.pkg.cpv().name == word).collect()
    };
    let cps: std::collections::BTreeSet<&str> = found.iter().map(|i| cp_of(&i.pkg.cpv)).collect();
    match cps.len() {
        0 => Err(format!("{word} is not installed")),
        1 => Ok(found),
        _ => Err(format!(
            "{word} is ambiguous: {}",
            cps.into_iter().collect::<Vec<_>>().join(", ")
        )),
    }
}

fn remove(o: &Opts) -> Result<(), String> {
    if o.args.is_empty() {
        return Err("remove what? (yoi remove NAME...)".into());
    }
    let inst = installed(o)?;
    let mut doomed: Vec<&Installed> = Vec::new();
    for w in &o.args {
        doomed.extend(installed_matches(&inst, w)?);
    }
    let gone: std::collections::HashSet<&str> = doomed.iter().map(|i| i.pkg.cpv.as_str()).collect();
    if !o.force {
        let mut needed = Vec::new();
        for user in inst.iter().filter(|i| !gone.contains(i.pkg.cpv.as_str())) {
            let Ok(deps) = Dep::parse(&user.pkg.rdepend, user.pkg.use_set()) else { continue };
            for d in &deps {
                // Only plain atoms: a || group may have another choice.
                let Dep::Atom(a) = d else { continue };
                if a.blocker != Blocker::None {
                    continue;
                }
                let ok = |i: &&Installed| a.matches(&i.pkg.candidate());
                let left = inst.iter().filter(|i| !gone.contains(i.pkg.cpv.as_str())).any(|i| ok(&i));
                if !left && doomed.iter().any(ok) {
                    needed.push(format!("{} needs {a}", user.pkg.cpv));
                }
            }
        }
        if !needed.is_empty() {
            return Err(format!(
                "other packages need what you remove (--force to remove anyway):\n       {}",
                needed.join("\n       ")
            ));
        }
    }
    println!("\nPackages to remove ({}):", doomed.len());
    for d in &doomed {
        println!("  {}", d.pkg.cpv);
    }
    if o.dry_run || !confirm(o, "\nRemove them?") {
        return Ok(());
    }
    let _l = lock(o)?;
    let mut owners = Owners::load(&inst).map_err(|e| e.to_string())?;
    let scripts = scripts(o);
    for d in doomed {
        println!("removing {}", d.pkg.cpv);
        for note in merge::remove(&o.root, d, &mut owners, &scripts).map_err(|e| e.to_string())? {
            println!("  note: {note}");
        }
    }
    ldconfig(&o.root);
    Ok(())
}

fn search(o: &Opts) -> Result<(), String> {
    let idx = load_index(o)?;
    let inst = installed(o)?;
    let mut out = io::BufWriter::new(io::stdout().lock());
    for p in idx.search(&o.args) {
        let cp = cp_of(&p.cpv);
        let mark = if inst.iter().any(|i| cp_of(&i.pkg.cpv) == cp) { " [installed]" } else { "" };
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
    let atom = Resolver::new(&idx, &inst).target_atom(word)?;
    let cp = atom.cp();
    let Some(p) = idx.versions(&cp).next() else { return Err(format!("{cp}: not found")) };
    println!("Name        : {cp}");
    println!("Version     : {}", p.cpv().version);
    println!("Description : {}", p.desc);
    println!("Slot        : {}", p.slot_name());
    println!("License     : {}", p.license);
    println!("USE         : {}", p.use_flags);
    println!("Depends on  : {}", p.rdepend);
    println!("Download    : {}", mib(p.size));
    let here: Vec<String> = inst
        .iter()
        .filter(|i| cp_of(&i.pkg.cpv) == cp)
        .map(|i| i.pkg.cpv().version.to_string())
        .collect();
    println!("Installed   : {}", if here.is_empty() { "no".into() } else { here.join(" ") });
    Ok(())
}

fn list(o: &Opts) -> Result<(), String> {
    let mut out = io::BufWriter::new(io::stdout().lock());
    for i in installed(o)? {
        let _ = writeln!(out, "{} {}", cp_of(&i.pkg.cpv), i.pkg.cpv().version);
    }
    Ok(())
}
