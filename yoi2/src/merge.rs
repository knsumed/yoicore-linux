// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! Installing a binary package into a root and removing one, as Portage
//! does: file collisions against other packages, configuration files kept
//! under /etc (`._cfg0000_` copies), CONTENTS and vdb entries written last.

use crate::gpkg;
use crate::index::cp_of;
use crate::scripts::Scripts;
use crate::vdb::{self, Entry, Installed};
use md5::{Digest, Md5};
use std::collections::{hash_map, BTreeMap, BTreeSet, HashMap, HashSet};
use std::ffi::{c_char, CString, OsStr};
use std::fs;
use std::io::{self, Read};
use std::os::unix::ffi::OsStrExt;
use std::os::unix::fs::{lchown, DirBuilderExt, MetadataExt};
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicUsize, Ordering};
use std::sync::Arc;

fn err(msg: String) -> io::Error {
    io::Error::other(msg)
}

/// Where paths really are under a root. Directory links (/bin -> usr/bin) are
/// followed inside the root, so one file has one name whatever path a
/// package uses for it, and an absolute link never leaves `--root`.
pub struct Real<'a> {
    root: &'a Path,
    dirs: HashMap<String, String>,
    /// The directory of the last file: most have the same as the one before.
    last: (String, String),
}

impl<'a> Real<'a> {
    pub fn new(root: &'a Path) -> Real<'a> {
        Real { root, dirs: HashMap::new(), last: Default::default() }
    }

    /// `path` with its parent directories resolved; its last part is kept.
    pub fn file(&mut self, path: &str) -> String {
        let (parent, name) = path.rsplit_once('/').unwrap_or(("", path));
        if parent != self.last.0 {
            self.last = (parent.to_string(), self.dir(parent, 0));
        }
        [&self.last.1, "/", name].concat()
    }

    /// The directory `path`, resolved to its last part ("" is the root).
    fn dir(&mut self, path: &str, depth: u32) -> String {
        let path = path.trim_end_matches('/');
        let Some((parent, name)) = path.rsplit_once('/') else { return String::new() };
        if let Some(d) = self.dirs.get(path) {
            return d.clone();
        }
        let parent = self.dir(parent, depth);
        let mut real = match name {
            "" | "." => parent.clone(),
            ".." => parent.rsplit_once('/').map_or("", |(p, _)| p).to_string(),
            _ => format!("{parent}/{name}"),
        };
        if depth < 40
            && let Ok(link) = fs::read_link(under(self.root, &real)) {
                let link = link.to_string_lossy();
                let to = if link.starts_with('/') { link.into_owned() } else { format!("{parent}/{link}") };
                real = self.dir(&to, depth + 1);
            }
        self.dirs.insert(path.to_string(), real.clone());
        real
    }
}

/// Who owns which path ([`Real`] names), read from every CONTENTS file once
/// per command.
pub struct Owners {
    files: HashMap<String, Arc<str>>,
    /// Files that several packages list, with all of them: a file that moved
    /// from one to the other in an interrupted update, or two versions of one
    /// package. Deleted with the last of them.
    contested: HashMap<String, BTreeSet<String>>,
    dirs: HashMap<String, u32>,
    /// Packages this command replaces: the new ones may take their files.
    pub leaving: HashSet<String>,
    /// Bring back configuration files the user deleted (`--reinstall`).
    pub restore: bool,
    /// The package to install next was in an update that was cut short: an
    /// empty configuration file is damage, not the user's.
    pub cut: bool,
    /// Libraries of replaced versions, by package, with their [`Real`] names:
    /// they stay until the programs that use them are replaced too.
    old_libs: Vec<(String, Vec<(String, Entry)>)>,
    /// A library was installed or removed: `ldconfig` has to run.
    pub libs_changed: bool,
    protect: Vec<String>,
    unprotect: Vec<String>,
}

impl Owners {
    pub fn load(root: &Path, installed: &[Installed]) -> io::Result<Owners> {
        Owners::load_named(root, installed, None)
    }

    /// Only of files and directories with these names, whatever directory
    /// they are in: enough to look them up, or to remove them.
    pub fn load_named(root: &Path, installed: &[Installed], names: Option<&HashSet<&str>>) -> io::Result<Owners> {
        let mut o = Owners {
            files: HashMap::new(),
            contested: HashMap::new(),
            dirs: HashMap::new(),
            leaving: HashSet::new(),
            restore: false,
            cut: false,
            old_libs: Vec::new(),
            libs_changed: false,
            // As the profile has it; packages add to both in /etc/env.d, the
            // user in make.conf.
            protect: vec!["/etc".into()],
            unprotect: vec!["/etc/env.d".into()],
        };
        for file in ["etc/env.d", "etc/yoi/make.conf"] {
            let text = crate::world::config_text(&crate::world::place(root, file))?;
            for (key, list) in [("CONFIG_PROTECT", &mut o.protect), ("CONFIG_PROTECT_MASK", &mut o.unprotect)] {
                for word in shell_words(&text, key) {
                    // Incremental, as in Portage: `-*` and `-/dir` take away.
                    match word.strip_prefix('-') {
                        Some("*") => list.clear(),
                        Some(w) => list.retain(|d| d != w),
                        None if word.starts_with('/') => list.push(word),
                        None => {} // ${CONFIG_PROTECT}
                    }
                }
            }
        }
        let parts = vdb::in_parallel(installed, |part| {
            let mut real = Real::new(root);
            let mut read = |i: &Installed| {
                let mut paths = Paths::default();
                i.paths(names, |dir, path| paths.add(&mut real, dir, path))?;
                Ok(paths)
            };
            part.iter().map(&mut read).collect::<io::Result<Vec<_>>>()
        });
        let parts = parts.into_iter().collect::<io::Result<Vec<_>>>()?;
        o.files.reserve(parts.iter().flatten().map(|p| p.files.len()).sum());
        for (i, paths) in installed.iter().zip(parts.into_iter().flatten()) {
            o.add_paths(&i.pkg.cpv, paths);
        }
        Ok(o)
    }

    fn add(&mut self, real: &mut Real, cpv: &str, entries: &[Entry]) {
        self.libs_changed |= has_libs(entries);
        self.add_paths(cpv, Paths::of(real, entries));
    }

    fn add_paths(&mut self, cpv: &str, Paths { files, dirs }: Paths) {
        let cpv: Arc<str> = cpv.into();
        for path in files {
            match self.files.entry(path) {
                hash_map::Entry::Vacant(e) => drop(e.insert(cpv.clone())),
                hash_map::Entry::Occupied(mut e) => {
                    let o = e.insert(cpv.clone());
                    if o != cpv {
                        self.contested.entry(e.key().clone()).or_default().extend([o.to_string(), cpv.to_string()]);
                    }
                }
            }
        }
        for d in dirs {
            *self.dirs.entry(d).or_default() += 1;
        }
    }

    fn forget(&mut self, real: &mut Real, cpv: &str, entries: &[Entry]) {
        self.libs_changed |= has_libs(entries);
        let Paths { files, dirs } = Paths::of(real, entries);
        for path in files {
            if let Some(all) = self.contested.get_mut(&path) {
                all.remove(cpv);
                if let Some(o) = all.first() {
                    self.files.insert(path.clone(), o.as_str().into());
                }
                if all.len() < 2 {
                    self.contested.remove(&path);
                }
            } else if self.owner(&path) == Some(cpv) {
                self.files.remove(&path);
            }
        }
        for d in dirs {
            if let Some(n) = self.dirs.get_mut(&d) {
                *n = n.saturating_sub(1);
            }
        }
    }

    /// The package that owns `path` (a [`Real`] name).
    pub fn owner(&self, path: &str) -> Option<&str> {
        self.files.get(path).map(|o| &**o)
    }

    /// Whether `path` is configuration the user may have changed.
    pub fn protected(&self, path: &str) -> bool {
        // The longest directory decides.
        let within = |list: &[String]| {
            let dirs = list.iter().map(|d| d.trim_end_matches('/'));
            dirs.filter(|d| path.strip_prefix(d).is_some_and(|r| r.is_empty() || r.starts_with('/'))).map(|d| d.len() + 1).max()
        };
        within(&self.protect) > within(&self.unprotect)
    }
}

/// The [`Real`] names of what a package has.
#[derive(Default)]
struct Paths {
    files: Vec<String>,
    dirs: HashSet<String>,
}

impl Paths {
    fn of(real: &mut Real, entries: &[Entry]) -> Paths {
        let mut p = Paths { files: Vec::with_capacity(entries.len()), dirs: HashSet::new() };
        for e in entries {
            p.add(real, matches!(e, Entry::Dir(_)), e.path());
        }
        p
    }

    fn add(&mut self, real: &mut Real, dir: bool, path: &str) {
        if dir {
            self.dirs.insert(real.dir(path, 0));
        } else {
            self.files.push(real.file(path));
        }
    }
}

fn has_libs(entries: &[Entry]) -> bool {
    entries.iter().any(|e| !matches!(e, Entry::Dir(_)) && e.path().contains(".so"))
}

/// The words of every `KEY="..."` (over several lines too) in a shell-like
/// file. shortcut: variables and `source` are not followed, a `-` that takes
/// them away neither; ask Portage if users need that.
fn shell_words(text: &str, key: &str) -> Vec<String> {
    let mut out = Vec::new();
    let mut rest = text;
    while !rest.is_empty() {
        let line = rest.split('\n').next().unwrap_or("");
        let mut used = line.len();
        let start = line.trim_start();
        let start = start.strip_prefix("export ").unwrap_or(start);
        if let Some((k, v)) = start.split_once('=').filter(|(k, _)| k.chars().all(|c| c.is_alphanumeric() || c == '_')) {
            let from = v.as_ptr() as usize - rest.as_ptr() as usize;
            let value = match v.chars().next().filter(|c| ['"', '\''].contains(c)) {
                Some(q) => {
                    let body = &rest[from + 1..];
                    let end = body.find(q).unwrap_or(body.len());
                    used = used.max(from + 1 + end);
                    &body[..end]
                }
                None => v.split_whitespace().next().unwrap_or(""),
            };
            if k == key {
                out.extend(value.split_whitespace().filter(|w| *w != "\\").map(str::to_string));
            }
        }
        rest = rest[used..].split_once('\n').map_or("", |(_, r)| r);
    }
    out
}

fn under(root: &Path, path: &str) -> PathBuf {
    root.join(path.trim_start_matches('/'))
}

pub fn md5_file(path: &Path) -> io::Result<String> {
    let mut f = fs::File::open(path)?;
    let mut h = Md5::new();
    let mut buf = vec![0u8; 1 << 16];
    loop {
        let n = f.read(&mut buf)?;
        if n == 0 {
            break;
        }
        h.update(&buf[..n]);
    }
    Ok(hex(&h.finalize()))
}

pub fn hex(bytes: &[u8]) -> String {
    bytes.iter().map(|b| format!("{b:02x}")).collect()
}

/// The staged tree, parents before children, in a stable order.
fn walk(base: &Path, rel: &str, out: &mut Vec<(String, fs::Metadata)>) -> io::Result<()> {
    let mut names: Vec<_> = fs::read_dir(base.join(rel.trim_start_matches('/')))?
        .map(|e| e?.file_name().into_string().map_err(|n| err(format!("{n:?}: the file name is not UTF-8"))))
        .collect::<io::Result<_>>()?;
    names.sort();
    for n in names {
        let r = format!("{rel}/{n}");
        let m = fs::symlink_metadata(base.join(r.trim_start_matches('/')))?;
        let is_dir = m.is_dir();
        out.push((r.clone(), m));
        if is_dir {
            walk(base, &r, out)?;
        }
    }
    Ok(())
}

/// Where each file of the staged tree is just before it is renamed into
/// place. Copies that were not used go away with it.
struct Ready {
    from: Vec<PathBuf>,
    copies: Vec<PathBuf>,
}

impl Drop for Ready {
    fn drop(&mut self) {
        for c in &self.copies {
            let _ = fs::remove_file(c);
        }
    }
}

/// Makes every file of the tree ready for a rename: files for another file
/// system than the staging directory's are copied there under another name.
/// A full or read-only disk stops the install here, with nothing changed.
fn make_ready(root: &Path, image: &Path, tree: &[(String, fs::Metadata)]) -> io::Result<Ready> {
    let mut ready = Ready { from: Vec::new(), copies: Vec::new() };
    let mut real = Real::new(root);
    // By parent directory: the nearest one that exists, whether it needs copies.
    let mut near: HashMap<PathBuf, (PathBuf, bool)> = HashMap::new();
    let mut links: HashMap<(u64, u64), PathBuf> = HashMap::new();
    for (rel, m) in tree {
        let from = under(image, rel);
        if m.is_dir() {
            ready.from.push(from);
            continue;
        }
        let target = under(root, &real.file(rel));
        let parent = target.parent().unwrap_or(root).to_path_buf();
        if !near.contains_key(&parent) {
            let dir = parent.ancestors().find(|d| d.is_dir()).unwrap_or(root).to_path_buf();
            let copy = needs_copy(image, &dir).map_err(|e| io::Error::new(e.kind(), format!("{}: {e}", dir.display())))?;
            near.insert(parent.clone(), (dir, copy));
        }
        let (dir, copy) = &near[&parent];
        if !copy {
            ready.from.push(from);
            continue;
        }
        let to = dir.join(format!(".yoi-new-{}", ready.copies.len()));
        let _ = fs::remove_file(&to);
        ready.copies.push(to.clone());
        let id = (fs::metadata(dir)?.dev(), m.ino());
        let linked = m.nlink() > 1 && links.get(&id).is_some_and(|first| fs::hard_link(first, &to).is_ok());
        if !linked {
            copy_whole(&from, &to)?;
            links.insert(id, to.clone());
        }
        ready.from.push(to);
    }
    Ok(ready)
}

/// Whether a file next to `image` cannot be renamed into `dir`; an error if
/// `dir` cannot be written at all.
fn needs_copy(image: &Path, dir: &Path) -> io::Result<bool> {
    let (probe, there) = (image.with_file_name("probe"), dir.join(".yoi-new-probe"));
    fs::File::create(&probe)?;
    match fs::rename(&probe, &there) {
        Ok(()) => fs::remove_file(&there).map(|()| false),
        Err(e) if e.raw_os_error() == Some(EXDEV) => Ok(true),
        Err(e) => Err(e),
    }
}

const EXDEV: i32 = 18;

/// Copies a file or a link with its owner, mode, date and attributes (file
/// capabilities).
fn copy_whole(from: &Path, to: &Path) -> io::Result<()> {
    let m = fs::symlink_metadata(from)?;
    let link = m.file_type().is_symlink();
    if link {
        std::os::unix::fs::symlink(fs::read_link(from)?, to)?;
    } else {
        fs::copy(from, to)?;
    }
    if gpkg::is_root() {
        lchown(to, Some(m.uid()), Some(m.gid()))?;
    }
    if !link {
        // After the owner: changing it clears setuid and capabilities.
        for name in xattr::list(from)? {
            if let Some(v) = xattr::get(from, &name)? {
                xattr::set(to, &name, &v)?;
            }
        }
        fs::set_permissions(to, m.permissions())?;
    }
    let date = filetime::FileTime::from_last_modification_time(&m);
    filetime::set_symlink_file_times(to, date, date)
}

/// Whether the file at `target` is what `entry` describes.
pub fn same(entry: &Entry, target: &Path) -> io::Result<bool> {
    let m = match fs::symlink_metadata(target) {
        Err(e) if e.kind() == io::ErrorKind::NotFound => return Ok(false),
        m => m?,
    };
    Ok(match entry {
        Entry::Dir(_) => m.is_dir(),
        Entry::Obj { md5, .. } => m.is_file() && md5_file(target)? == *md5,
        Entry::Sym { target: to, .. } => {
            m.file_type().is_symlink() && fs::read_link(target)?.to_string_lossy() == to.as_str()
        }
    })
}

/// Same content, whatever the date.
fn same_entry(a: &Entry, b: &Entry) -> bool {
    match (a, b) {
        (Entry::Obj { md5: a, .. }, Entry::Obj { md5: b, .. }) => a == b,
        (Entry::Sym { target: a, .. }, Entry::Sym { target: b, .. }) => a == b,
        _ => false,
    }
}

/// Where the new version of a configuration file goes: the last copy if it
/// already holds the same thing, else the next free name.
fn cfg_name(target: &Path, new: &Entry) -> io::Result<PathBuf> {
    let name = target.file_name().unwrap_or_default().to_string_lossy().into_owned();
    let mut last: Option<PathBuf> = None;
    for i in 0..10000 {
        let p = target.with_file_name(format!("._cfg{i:04}_{name}"));
        if fs::symlink_metadata(&p).is_err() {
            return match last {
                Some(l) if same(new, &l)? => Ok(l),
                _ => Ok(p),
            };
        }
        last = Some(p);
    }
    Err(err(format!("{}: too many ._cfg copies", target.display())))
}

/// What one install or remove did that the user should know.
pub type Notes = Vec<String>;

/// Where [`install`] unpacks the package `cpv` before merging it.
pub fn stage_dir(root: &Path, cpv: &str) -> PathBuf {
    stage_root(root).join(cpv.replace('/', "--"))
}

/// Not in /var/tmp: there any user could put his own files in the place of
/// the ones whose signature was just checked.
pub fn stage_root(root: &Path) -> PathBuf {
    root.join("var/cache/yoi/stage")
}

/// The files of an unpacked package, parents first, and their CONTENTS.
#[derive(Default)]
pub struct Image {
    tree: Vec<(String, fs::Metadata)>,
    contents: Vec<Entry>,
}

impl Image {
    /// Reads `image`; files that did not change since `before` are not hashed
    /// again, nor are those of `sums`.
    fn read(image: &Path, before: &Image, sums: &HashMap<String, String>) -> io::Result<Image> {
        let mut tree = Vec::new();
        if image.exists() {
            walk(image, "", &mut tree)?;
        }
        let id = |m: &fs::Metadata| (m.ino(), m.len(), m.ctime(), m.ctime_nsec());
        let known: HashMap<_, _> = before.tree.iter().zip(&before.contents).map(|((rel, m), e)| (rel, (id(m), e))).collect();
        let entry = |(rel, m): &(String, fs::Metadata)| match known.get(rel) {
            Some((same, e)) if *same == id(m) => Ok((*e).clone()),
            _ => image_entry(image, rel, m, sums.get(rel)),
        };
        let contents = tree.iter().map(entry).collect::<io::Result<_>>()?;
        Ok(Image { tree, contents })
    }
}

/// Unpacks the image of `pkg` (the index's `cpv`) into its stage dir; safe
/// to run ahead of time and in parallel, the merge itself stays in order.
pub fn unpack(root: &Path, pkg: &Path, cpv: &str) -> io::Result<Image> {
    let stage = stage_dir(root, cpv);
    let _ = fs::remove_dir_all(&stage);
    fs::DirBuilder::new().recursive(true).mode(0o700).create(&stage)?;
    let sums = gpkg::unpack_image(pkg, &stage)?;
    Image::read(&stage.join("image"), &Image::default(), &sums)
}

/// The package a gpkg holds; an error unless it is the one the list promised:
/// the signature of a package says nothing about the name it is offered under.
pub fn named(meta: &BTreeMap<String, Vec<u8>>, promised: &str) -> io::Result<String> {
    let text = |k: &str| meta.get(k).map(|v| String::from_utf8_lossy(v).trim().to_string()).unwrap_or_default();
    let cpv = format!("{}/{}", text("CATEGORY"), text("PF"));
    if cpv != promised {
        return Err(err(format!("is {} under a wrong name", cpv.escape_debug())));
    }
    Ok(cpv)
}

/// Installs one gpkg into `root`, replacing `old` (same package and slot);
/// `unpacked`: what [`unpack`] returned, if it already ran for it.
pub fn install(
    root: &Path,
    pkg: &Path,
    entry: &crate::index::Pkg,
    old: Option<&Installed>,
    owners: &mut Owners,
    scripts: &Scripts,
    unpacked: Option<Image>,
) -> io::Result<Notes> {
    let expect_cpv = entry.cpv.as_str();
    let mut notes = Notes::new();
    let meta = gpkg::read_metadata(pkg)?;
    let text = |k: &str| {
        meta.get(k).map(|v| String::from_utf8_lossy(v).trim().to_string()).unwrap_or_default()
    };
    let cpv = named(&meta, expect_cpv)?;
    let pf = text("PF");
    let stage = stage_dir(root, &cpv);
    let old_contents = old.map(Installed::contents).transpose()?.unwrap_or_default();
    let cat_dir = root.join(vdb::VDB).join(text("CATEGORY"));
    let dest = cat_dir.join(&pf);
    // Portage's own name for an unfinished entry: it ignores and cleans it.
    let tmp = cat_dir.join(format!("-MERGING-{pf}"));
    let mut preinst = text("DEFINED_PHASES").split_whitespace().any(|p| p == "preinst");
    let env = meta.get("environment.bz2").map(Vec::as_slice).filter(|_| preinst);
    let old_version = old.map(|o| o.pkg.cpv().version.to_string());
    let skipped = scripts.usual_preinst(root, env, old_version.as_deref());
    preinst &= skipped.is_none();
    let mut account = false; // made here, without the package's scripts
    if dest.join(vdb::UNFINISHED).exists() {
        fs::remove_dir_all(&dest)?; // left by an interrupted install
    }
    let maybe_account = preinst && old.is_none() && cpv.starts_with("acct-");
    if old.is_some() || preinst && !maybe_account {
        scripts.wait(&mut notes);
    }
    let image = stage.join("image");
    let portage_tmp = stage.join("portage-tmp");
    let version = entry.cpv().version.to_string();
    let replaced = [("REPLACED_BY_VERSION", OsStr::new(&version))];
    let mut early = false; // vdb entry made only so Portage finds the ebuild for preinst
    let result = (|| -> io::Result<Vec<Entry>> {
        let mut files = match unpacked {
            Some(files) => files,
            None => unpack(root, pkg, &cpv)?,
        };
        if maybe_account {
            account = scripts.account(root, env, &image)?;
            if account {
                files = Image::read(&image, &files, &HashMap::new())?;
            } else {
                scripts.wait(&mut notes);
            }
        }
        if preinst && !account {
            // Portage runs an ebuild only from a repository or the vdb.
            let mut lent = None;
            if dest.exists() {
                // Another build of the installed version: its own scripts.
                let files = ["DEFINED_PHASES", "EAPI", "environment.bz2", &format!("{pf}.ebuild")];
                lent = Some(exchange_files(&dest, files.map(|k| (k.to_string(), meta.get(k).cloned())).into())?);
            } else {
                fs::create_dir_all(&dest)?;
                early = true;
                fs::write(dest.join(vdb::UNFINISHED), "")?;
                for (k, v) in &meta {
                    fs::write(dest.join(k), v)?;
                }
            }
            let done = scripts.preinst(root, &dest, &image, &portage_tmp, old_version.as_deref(), &mut notes);
            if let Some(files) = lent {
                exchange_files(&dest, files)?;
            }
            done?;
            files = Image::read(&image, &files, &HashMap::new())?;
        }
        if own_by_name(root, &stage, &files.tree)? {
            files = Image::read(&image, &files, &HashMap::new())?;
        }
        let Image { tree, contents } = files;
        let mut real = Real::new(root);
        let old_files: HashMap<String, Entry> = old_contents.iter().map(|e| (real.file(e.path()), e.clone())).collect();
        let obstacles = check_collisions(root, &tree, &contents, &cpv, &old_files, owners, &mut notes)?;

        // The complete vdb entry, before any file of the system changes: a
        // full disk stops here. Portage sees it once it is renamed.
        fs::create_dir_all(&cat_dir)?;
        let _ = fs::remove_dir_all(&tmp);
        fs::create_dir(&tmp)?;
        for (k, v) in &meta {
            fs::write(tmp.join(k), v)?;
        }
        // Portage records the binhost build id; gpkg metadata may lack it.
        if !meta.contains_key("BUILD_ID") && !entry.build_id.is_empty() {
            fs::write(tmp.join("BUILD_ID"), format!("{}\n", entry.build_id))?;
        }
        let lines: String = contents.iter().map(|e| e.line() + "\n").collect();
        fs::write(tmp.join("CONTENTS"), lines)?;
        let counter = vdb::next_counter(root)?;
        fs::write(tmp.join("COUNTER"), counter.to_string())?;
        vdb::set_counter(root, counter)?;
        let ready = make_ready(root, &image, &tree)?;

        if let Some(o) = old {
            scripts.run(root, &o.dir, "prerm", &replaced, &mut notes);
        }
        (|| {
            clear(root, &obstacles, &old_files, owners, &mut notes)?;
            merge_files(root, &ready.from, &tree, &contents, &old_contents, owners, &mut notes)?;
            let Some(o) = old else { return Ok(()) };
            // Files of the replaced version that the new one no longer has.
            let mut real = Real::new(root);
            let new: HashSet<String> = contents.iter().map(|e| real.file(e.path())).collect();
            let stale: Vec<(String, Entry)> = old_files.into_iter().filter(|(p, _)| !new.contains(p)).collect();
            let (libs, stale): (Vec<_>, Vec<_>) = stale.into_iter().partition(|(p, e)| !matches!(e, Entry::Dir(_)) && is_lib(p));
            unmerge(root, &o.pkg.cpv, &stale, owners, &mut notes)?;
            if !libs.is_empty() {
                let dirs = stale.into_iter().filter(|(_, e)| matches!(e, Entry::Dir(_)));
                owners.old_libs.push((o.pkg.cpv.clone(), libs.into_iter().chain(dirs).collect()));
            }
            Ok(())
        })()
        .map_err(|e: io::Error| {
            err(format!("{cpv}: {e}\n       only part of its files are in place: solve this, then repeat the command"))
        })?;
        Ok(contents)
    })();
    if result.is_err() {
        let _ = fs::remove_dir_all(&stage);
        let _ = fs::remove_dir_all(&tmp);
        if early {
            let _ = fs::remove_dir_all(&dest);
        }
    }
    let contents = result?;
    if old.is_some() {
        scripts.changed(&cpv);
    }

    // The new entry appears before the old one goes: stopped in between, the
    // package is still known.
    let old_dir = old.map(|o| &o.dir).filter(|d| d.exists());
    if old_dir == Some(&dest) {
        scripts.run(root, &dest, "postrm", &replaced, &mut notes);
    }
    if !dest.exists() {
        fs::rename(&tmp, &dest)?;
    } else if swap(&tmp, &dest) {
        fs::remove_dir_all(&tmp)?;
    } else {
        // shortcut: a kill between these two loses the entry, where the file
        // system cannot swap (overlayfs).
        remove_entry(&dest)?;
        fs::rename(&tmp, &dest)?;
    }
    if let Some(d) = old_dir.filter(|d| **d != dest) {
        scripts.run(root, d, "postrm", &replaced, &mut notes);
        remove_entry(d)?;
    }
    let mut real = Real::new(root);
    if let Some(o) = old {
        owners.forget(&mut real, &o.pkg.cpv, &old_contents);
    }
    owners.add(&mut real, &cpv, &contents);
    // Nothing waits for the scripts of a package that replaces none.
    let later = old.is_none();
    if sets_env(&contents) || sets_env(&old_contents) {
        scripts.env_update(root, later, &mut notes);
    }

    preinst &= !account;
    let build = preinst.then_some(portage_tmp.as_path());
    if !account {
        scripts.postinst(root, &dest, build, skipped, old_version.as_deref(), &mut notes);
    }
    if preinst {
        scripts.remove(stage);
    } else {
        let _ = fs::remove_dir_all(&stage);
    }
    Ok(notes)
}

/// Gives the files of `stage/image` to the users and groups of `root` with
/// the names they had on the build machine, whose numbers can be others'
/// here. A name that is unknown here keeps its number, as with Portage.
fn own_by_name(root: &Path, stage: &Path, tree: &[(String, fs::Metadata)]) -> io::Result<bool> {
    let ids = fs::read_to_string(stage.join("ids")).unwrap_or_default();
    let here = |kind: &str, name: &str| -> Option<u32> {
        let file = if kind == "u" { "etc/passwd" } else { "etc/group" };
        let text = fs::read_to_string(root.join(file)).ok()?;
        text.lines().find_map(|l| l.strip_prefix(name)?.strip_prefix(':')?.split(':').nth(1)?.parse().ok())
    };
    let mut other = HashMap::new();
    for l in ids.lines() {
        let mut w = l.splitn(3, ' ');
        if let (Some(kind), Some(Ok(id)), Some(name)) = (w.next(), w.next().map(str::parse::<u32>), w.next())
            && let Some(new) = here(kind, name).filter(|n| *n != id)
        {
            other.insert((kind == "u", id), new);
        }
    }
    let mut changed = false;
    for (rel, m) in tree {
        let (uid, gid) = (other.get(&(true, m.uid())).copied(), other.get(&(false, m.gid())).copied());
        if uid.is_none() && gid.is_none() || !crate::gpkg::is_root() {
            continue;
        }
        let path = stage.join("image").join(rel.trim_start_matches('/'));
        // shortcut: loses file capabilities, which packages set in postinst (fcaps.eclass).
        lchown(&path, uid, gid)?;
        if !m.is_symlink() {
            fs::set_permissions(&path, m.permissions())?; // chown clears setuid
        }
        changed = true;
    }
    Ok(changed)
}

/// Writes these files of a directory (`None`: no such file) and returns what
/// they were.
fn exchange_files(dir: &Path, files: Vec<(String, Option<Vec<u8>>)>) -> io::Result<Vec<(String, Option<Vec<u8>>)>> {
    files
        .into_iter()
        .map(|(name, new)| {
            let path = dir.join(&name);
            let old = fs::read(&path).ok();
            match new {
                Some(data) => fs::write(&path, data)?,
                None => remove_if_present(&path)?,
            }
            Ok((name, old))
        })
        .collect()
}

/// Swaps two directories in one step; false where that is not possible.
fn swap(a: &Path, b: &Path) -> bool {
    unsafe extern "C" {
        fn renameat2(from_dir: i32, from: *const c_char, to_dir: i32, to: *const c_char, flags: u32) -> i32;
    }
    const AT_FDCWD: i32 = -100;
    const RENAME_EXCHANGE: u32 = 2;
    let path = |p: &Path| CString::new(p.as_os_str().as_bytes());
    let (Ok(a), Ok(b)) = (path(a), path(b)) else { return false };
    // SAFETY: two valid C strings that outlive the call.
    unsafe { renameat2(AT_FDCWD, a.as_ptr(), AT_FDCWD, b.as_ptr(), RENAME_EXCHANGE) == 0 }
}

fn sets_env(entries: &[Entry]) -> bool {
    entries.iter().any(|e| e.path().starts_with("/etc/env.d/"))
}

/// `libfoo.so`, `libfoo.so.1`.
fn is_lib(path: &str) -> bool {
    path.ends_with(".so") || path.rsplit('/').next().is_some_and(|n| n.contains(".so."))
}

/// Deletes the libraries of the replaced versions at the end, except those
/// that an installed program is still linked to. shortcut: such a library
/// belongs to no package afterwards, and nothing deletes it later.
pub fn drop_old_libs(root: &Path, owners: &mut Owners) -> io::Result<Notes> {
    let mut notes = Notes::new();
    if owners.old_libs.is_empty() {
        return Ok(notes);
    }
    let installed = vdb::read_all(root)?;
    let unsure = installed.iter().any(|i| i.is_damaged());
    let all = |file: &str| installed.iter().flat_map(|i| i.libs(file)).collect::<HashSet<String>>();
    let provided = all("PROVIDES");
    let name = |p: &str| p.rsplit(['/', ':']).next().unwrap_or(p).to_string();
    let mut wanted: HashSet<String> = all("REQUIRES").iter().filter(|l| !provided.contains(*l)).map(|l| name(l)).collect();
    for (cpv, files) in std::mem::take(&mut owners.old_libs) {
        // libfoo.so.1 -> libfoo.so.1.2 needs both.
        let mut kept: HashSet<String> = HashSet::new();
        while let Some((p, e)) = files.iter().find(|(p, e)| {
            !matches!(e, Entry::Dir(_)) && !kept.contains(p) && (unsure || wanted.contains(&name(p))) && owners.owner(p).is_none()
        }) {
            if let Entry::Sym { target, .. } = e {
                wanted.insert(name(target));
            }
            kept.insert(p.clone());
            notes.push(format!("{p} of {cpv} is kept: installed programs still use it"));
        }
        let gone: Vec<(String, Entry)> = files.into_iter().filter(|(p, _)| !kept.contains(p)).collect();
        unmerge(root, &cpv, &gone, owners, &mut notes)?;
    }
    Ok(notes)
}

/// Removes a vdb entry in one step: never a half-deleted one.
fn remove_entry(dir: &Path) -> io::Result<()> {
    let name = dir.file_name().unwrap_or_default().to_string_lossy();
    let gone = dir.with_file_name(format!("-MERGING-old-{name}"));
    let _ = fs::remove_dir_all(&gone);
    match fs::rename(dir, &gone) {
        Ok(()) => fs::remove_dir_all(gone),
        // overlayfs cannot rename a directory of its lower layer.
        Err(e) if e.raw_os_error() == Some(EXDEV) => {
            fs::write(dir.join(vdb::UNFINISHED), "")?;
            for f in fs::read_dir(dir)? {
                let f = f?;
                if f.file_name() != vdb::UNFINISHED {
                    fs::remove_file(f.path())?;
                }
            }
            fs::remove_dir_all(dir)
        }
        Err(e) => Err(e),
    }
}

/// The CONTENTS entry of a file of the unpacked image.
fn image_entry(image: &Path, rel: &str, m: &fs::Metadata, sum: Option<&String>) -> io::Result<Entry> {
    let from = under(image, rel);
    let (path, mtime) = (rel.to_string(), m.mtime().to_string());
    let e = if m.is_dir() {
        Entry::Dir(path)
    } else if m.file_type().is_symlink() {
        Entry::Sym { path, target: fs::read_link(&from)?.to_string_lossy().into_owned(), mtime }
    } else {
        Entry::Obj { path, md5: sum.map_or_else(|| md5_file(&from), |s| Ok(s.clone()))?, mtime }
    };
    // CONTENTS has no quoting: such a name could claim files of others.
    let line = e.line();
    if line.contains(char::is_control) || Entry::parse(&line).as_ref() != Some(&e) {
        return Err(err(format!("{rel:?}: file name not supported, not installed")));
    }
    Ok(e)
}

/// The same check as in [`install`], for before another package is removed.
pub fn collides(root: &Path, files: &Image, cpv: &str, old: Option<&Installed>, owners: &Owners) -> io::Result<()> {
    let old = old.map(Installed::contents).transpose()?.unwrap_or_default();
    let mut real = Real::new(root);
    let old = old.into_iter().map(|e| (real.file(e.path()), e)).collect();
    check_collisions(root, &files.tree, &files.contents, cpv, &old, owners, &mut Notes::new()).map(|_| ())
}

/// Refuses the package if it would overwrite another one's files; run
/// before anything is touched. Returns what [`clear`] has to take away first:
/// files where a directory comes, directories where a file comes.
fn check_collisions(
    root: &Path,
    tree: &[(String, fs::Metadata)],
    contents: &[Entry],
    cpv: &str,
    old: &HashMap<String, Entry>,
    owners: &Owners,
    notes: &mut Notes,
) -> io::Result<Vec<String>> {
    let mut real = Real::new(root);
    let mut collisions = Vec::new();
    let mut others = BTreeSet::new();
    let mut obstacles = Vec::new();
    let mut seen: HashMap<String, &Entry> = HashMap::new();
    let other = |path: &str| {
        owners.owner(path).filter(|o| *o != cpv && !owners.leaving.contains(*o) && !old.contains_key(path))
    };
    for ((rel, m), new) in tree.iter().zip(contents) {
        let path = real.file(rel);
        if !m.is_dir()
            && let Some(twin) = seen.insert(path.clone(), new).filter(|t| !same_entry(t, new)) {
                collisions.push(format!("{rel}: is {} on this system", twin.path()));
                continue;
            }
        let Ok(have) = fs::symlink_metadata(under(root, &path)) else { continue };
        if m.is_dir() && (have.is_dir() || under(root, &real.dir(rel, 0)).is_dir()) {
            continue;
        }
        if have.is_dir() {
            let mut inside = vec![(path.clone(), have)];
            walk(root, &path, &mut inside)?;
            let theirs = inside.iter().find_map(|(p, m)| match m.is_dir() {
                true => (owners.dirs.get(p).copied().unwrap_or(0) > u32::from(old.contains_key(p))).then_some("another package"),
                false => other(p),
            });
            match theirs {
                Some(o) => collisions.push(format!("{rel}: a directory of {o} is in the way of a file")),
                None => obstacles.push(path),
            }
            continue;
        }
        match owners.owner(&path) {
            Some(_) if other(&path).is_none() => {}
            Some(o) => {
                collisions.push(format!("{rel}: belongs to {o}"));
                // Its other slots can stay.
                let slot = fs::read_to_string(root.join(vdb::VDB).join(o).join("SLOT")).unwrap_or_default();
                let slot = slot.trim().split('/').next().filter(|s| !s.is_empty() && *s != "0");
                others.insert(cp_of(o).to_string() + &slot.map_or(String::new(), |s| format!(":{s}")));
            }
            None if m.is_dir() || owners.protected(rel) => {}
            // Its list of files was lost in a power cut.
            None if old.is_empty() && owners.leaving.contains(cpv) => {}
            None => notes.push(format!("{cpv}: replaced the unowned file {rel}")),
        }
        if m.is_dir() {
            obstacles.push(path);
        }
    }
    if collisions.is_empty() {
        return Ok(obstacles);
    }
    let n = collisions.len();
    collisions.truncate(10);
    let mut ways: Vec<String> = others.iter().map(|o| format!("sudo yoi remove {o}")).collect();
    if !old.is_empty() {
        ways.push(format!("sudo yoi hold {}  (keeps the version you have)", cp_of(cpv)));
    }
    let advice = match ways.is_empty() {
        true => String::new(),
        false => format!("\n  What comes after it waits too. Do one of these, then the same command again:\n    {}", ways.join("\n    ")),
    };
    Err(err(format!("{cpv}: {n} file collision(s), not installed:\n  {}{advice}", collisions.join("\n  "))))
}

/// Takes the obstacles away: deleted if they are the replaced version's (`old`)
/// and unchanged, else renamed, as Portage does.
fn clear(root: &Path, obstacles: &[String], old: &HashMap<String, Entry>, owners: &Owners, notes: &mut Notes) -> io::Result<()> {
    for path in obstacles {
        let target = under(root, path);
        let mut inside = vec![(path.clone(), fs::symlink_metadata(&target)?)];
        let is_dir = inside[0].1.is_dir();
        if is_dir {
            walk(root, path, &mut inside)?;
        }
        let mut disposable = true;
        for (p, m) in inside.iter().filter(|(_, m)| !m.is_dir()) {
            let ours = match old.get(p) {
                Some(e) => m.file_type().is_symlink() == matches!(e, Entry::Sym { .. })
                    && (!owners.protected(p) || same(e, &under(root, p))?),
                None => false,
            };
            disposable &= ours;
        }
        if disposable && is_dir {
            fs::remove_dir_all(&target)?;
        } else if disposable {
            fs::remove_file(&target)?;
        } else {
            let name = |n: u32| format!("{path}.backup.{n:04}");
            let free = (0..10000).map(name).find(|p| fs::symlink_metadata(under(root, p)).is_err());
            let free = free.ok_or_else(|| err(format!("{path}: too many .backup copies")))?;
            fs::rename(&target, under(root, &free))?;
            notes.push(format!("{path} was in the way: it is now {free}"));
        }
    }
    Ok(())
}

/// Moves the files (`from` and `contents` describe `tree`, in the same
/// order) into the root.
fn merge_files(
    root: &Path,
    from: &[PathBuf],
    tree: &[(String, fs::Metadata)],
    contents: &[Entry],
    old_entries: &[Entry],
    owners: &Owners,
    notes: &mut Notes,
) -> io::Result<()> {
    let old: HashMap<&str, &Entry> = old_entries.iter().map(|e| (e.path(), e)).collect();
    let mut real = Real::new(root);
    for (((rel, m), new), from) in tree.iter().zip(contents).zip(from) {
        let target = under(root, &real.file(rel));
        if m.is_dir() {
            if fs::symlink_metadata(&target).is_err() {
                fs::create_dir(&target)?;
                fs::set_permissions(&target, m.permissions())?;
                if gpkg::is_root() {
                    lchown(&target, Some(m.uid()), Some(m.gid()))?;
                }
            }
            continue;
        }
        let mut dest = target.clone();
        if owners.protected(rel) {
            let mut former = None;
            if !old.contains_key(rel.as_str())
                && let Some(o) = owners.owner(&real.file(rel)).filter(|o| owners.leaving.contains(*o)) {
                let list = fs::read_to_string(root.join(vdb::VDB).join(o).join("CONTENTS")).unwrap_or_default();
                former = list.lines().filter_map(Entry::parse).find(|e| e.path() == rel);
            }
            let old = old.get(rel.as_str()).copied().or(former.as_ref());
            let there = fs::symlink_metadata(&target).is_ok();
            let emptied = owners.cut && m.is_file() && m.len() > 0
                && fs::symlink_metadata(&target).is_ok_and(|m| m.is_file() && m.len() == 0);
            if emptied {
                notes.push(format!("{rel} was empty after the interrupted update: it is installed again"));
            }
            let mine = !emptied && match there {
                true => !same(new, &target)? && !old.map_or(Ok(false), |o| same(o, &target))?,
                false => old.is_some() && !owners.restore,
            };
            if mine {
                if old.is_some_and(|o| same_entry(o, new)) {
                    continue; // the package's own version did not change
                }
                dest = cfg_name(&target, new)?;
                let did = if there { "changed" } else { "deleted" };
                notes.push(format!("{rel}: you {did} it; the new version is {}", dest.display()));
            }
        }
        fs::rename(from, &dest).map_err(|e| io::Error::new(e.kind(), format!("{}: {e}", dest.display())))?;
    }
    Ok(())
}

/// Removes the files of `entries` (with their [`Real`] names) that still
/// belong to `cpv`.
fn unmerge(root: &Path, cpv: &str, entries: &[(String, Entry)], owners: &Owners, notes: &mut Notes) -> io::Result<()> {
    let mut real = Real::new(root);
    let mut sorted: Vec<&(String, Entry)> = entries.iter().collect();
    // Deepest paths first, so directories are empty when we reach them.
    sorted.sort_by(|a, b| b.1.path().cmp(a.1.path()));
    let (mut files, mut dirs) = (Vec::new(), Vec::new());
    for (path, e) in sorted {
        // A directory on the way has become a link: another file by now.
        if real.file(path) != *path {
            continue;
        }
        let target = under(root, path);
        if let Entry::Dir(d) = e {
            if owners.dirs.get(&real.dir(d, 0)).copied().unwrap_or(0) <= 1 {
                dirs.push(target);
            }
            continue;
        }
        if owners.owner(path).is_some_and(|o| o != cpv) || owners.contested.contains_key(path) {
            continue;
        }
        let Ok(m) = fs::symlink_metadata(&target) else { continue };
        // Another kind of file than the one installed: not the package's.
        if m.is_dir() || m.file_type().is_symlink() != matches!(e, Entry::Sym { .. }) {
            continue;
        }
        if owners.protected(e.path()) && !same(e, &target)? {
            notes.push(format!("{}: changed since install, kept", e.path()));
            continue;
        }
        files.push(target);
    }
    remove_files(&files)?;
    for dir in dirs {
        // Fails when not empty: other files live there.
        let _ = fs::remove_dir(dir);
    }
    Ok(())
}

/// Several at once: a big package has thousands of files. One thread per
/// directory at a time, as the kernel locks the directory.
fn remove_files(files: &[PathBuf]) -> io::Result<()> {
    let dirs: Vec<&[PathBuf]> = files.chunk_by(|a, b| a.parent() == b.parent()).collect();
    let next = AtomicUsize::new(0);
    let work = || {
        while let Some(dir) = dirs.get(next.fetch_add(1, Ordering::Relaxed)) {
            dir.iter().try_for_each(|f| remove_if_present(f))?;
        }
        Ok(())
    };
    let threads = if files.len() < 100 { 1 } else { std::thread::available_parallelism().map_or(1, |n| n.get()).min(dirs.len()) };
    std::thread::scope(|s| {
        let others: Vec<_> = (1..threads).map(|_| s.spawn(work)).collect();
        let mine = work();
        others.into_iter().map(|h| h.join().expect("removing files")).fold(mine, io::Result::and)
    })
}

fn remove_if_present(p: &Path) -> io::Result<()> {
    match fs::remove_file(p) {
        Err(e) if e.kind() == io::ErrorKind::NotFound => Ok(()),
        r => r,
    }
}

/// Removes an installed package: its files, then its vdb entry.
pub fn remove(
    root: &Path,
    inst: &Installed,
    owners: &mut Owners,
    scripts: &Scripts,
) -> io::Result<Notes> {
    let mut notes = Notes::new();
    let entries = inst.contents()?;
    scripts.wait(&mut notes);
    scripts.run(root, &inst.dir, "prerm", &[], &mut notes);
    let mut real = Real::new(root);
    let files: Vec<(String, Entry)> = entries.iter().map(|e| (real.file(e.path()), e.clone())).collect();
    unmerge(root, &inst.pkg.cpv, &files, owners, &mut notes)?;
    owners.forget(&mut Real::new(root), &inst.pkg.cpv, &entries);
    scripts.changed(&inst.pkg.cpv);
    scripts.run(root, &inst.dir, "postrm", &[], &mut notes);
    remove_entry(&inst.dir)?;
    if sets_env(&entries) {
        scripts.env_removed();
    }
    Ok(notes)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::gpkg::build;

    struct Env {
        dir: PathBuf,
        root: PathBuf,
    }

    impl Env {
        fn new(name: &str) -> Env {
            let dir = std::env::temp_dir().join(format!("yoi2-merge-{name}-{}", std::process::id()));
            let _ = fs::remove_dir_all(&dir);
            let root = dir.join("root");
            fs::create_dir_all(&root).unwrap();
            Env { dir, root }
        }

        fn pkg(&self, cpv: &str, files: &[(&str, Option<&str>, u32)]) -> PathBuf {
            let (cat, pf) = cpv.split_once('/').unwrap();
            let out = self.dir.join(format!("{pf}.gpkg.tar"));
            build::gpkg(
                &out,
                pf,
                &[("CATEGORY", &format!("{cat}\n")), ("PF", &format!("{pf}\n")), ("SLOT", "0\n")],
                files,
            );
            out
        }

        fn installed(&self) -> Vec<Installed> {
            vdb::read_all(&self.root).unwrap()
        }

        fn find(&self, cpv: &str) -> Installed {
            self.installed().into_iter().find(|i| i.pkg.cpv == cpv).unwrap()
        }

        fn install(&self, pkg: &Path, cpv: &str, old: Option<&Installed>) -> io::Result<Notes> {
            let mut owners = Owners::load(&self.root, &self.installed()).unwrap();
            let mut entry = crate::index::Pkg::default();
            entry.set("CPV", cpv);
            install(&self.root, pkg, &entry, old, &mut owners, &Scripts::none(), None)
        }
    }

    impl Drop for Env {
        fn drop(&mut self) {
            let _ = fs::remove_dir_all(&self.dir);
        }
    }

    const D: Option<&str> = None;

    #[test]
    fn install_upgrade_and_remove() {
        let env = Env::new("cycle");
        let v1 = env.pkg(
            "app-misc/foo-1",
            &[("usr", D, 0), ("usr/bin", D, 0), ("usr/bin/foo", Some("v1"), 0o755),
              ("usr/bin/old", Some("gone in v2"), 0o755), ("usr/bin/f", Some("-> foo"), 0),
              ("etc", D, 0), ("etc/foo.conf", Some("a=1\n"), 0o644)],
        );
        env.install(&v1, "app-misc/foo-1", None).unwrap();
        let r = &env.root;
        assert_eq!(fs::read_to_string(r.join("usr/bin/foo")).unwrap(), "v1");
        assert_eq!(fs::read_link(r.join("usr/bin/f")).unwrap(), Path::new("foo"));
        let inst = env.find("app-misc/foo-1");
        let contents = inst.contents().unwrap();
        assert!(contents.contains(&Entry::Dir("/usr/bin".into())));
        assert!(contents.iter().any(|e| matches!(e, Entry::Obj { path, md5, .. }
            if path == "/usr/bin/foo" && *md5 == hex(&Md5::digest(b"v1")))));
        assert_eq!(fs::read_to_string(inst.dir.join("SLOT")).unwrap(), "0\n");
        assert_eq!(fs::read_to_string(inst.dir.join("COUNTER")).unwrap(), "1");

        // The user edits the configuration; v2 must not overwrite it.
        fs::write(r.join("etc/foo.conf"), "a=mine\n").unwrap();
        let v2 = env.pkg(
            "app-misc/foo-2",
            &[("usr", D, 0), ("usr/bin", D, 0), ("usr/bin/foo", Some("v2"), 0o755),
              ("usr/bin/f", Some("-> foo"), 0), ("etc", D, 0), ("etc/foo.conf", Some("a=2\n"), 0o644)],
        );
        let notes = env.install(&v2, "app-misc/foo-2", Some(&inst)).unwrap();
        assert_eq!(fs::read_to_string(r.join("usr/bin/foo")).unwrap(), "v2");
        assert!(!r.join("usr/bin/old").exists(), "stale file of v1 removed");
        assert_eq!(fs::read_to_string(r.join("etc/foo.conf")).unwrap(), "a=mine\n");
        assert_eq!(fs::read_to_string(r.join("etc/._cfg0000_foo.conf")).unwrap(), "a=2\n");
        assert!(notes.iter().any(|n| n.contains("._cfg0000_foo.conf")), "{notes:?}");
        let names: Vec<String> = env.installed().iter().map(|i| i.pkg.cpv.clone()).collect();
        assert_eq!(names, ["app-misc/foo-2"]);
        assert_eq!(fs::read_to_string(env.find("app-misc/foo-2").dir.join("COUNTER")).unwrap(), "2");

        let inst = env.find("app-misc/foo-2");
        let mut owners = Owners::load(&env.root, &env.installed()).unwrap();
        let notes = remove(r, &inst, &mut owners, &Scripts::none()).unwrap();
        assert!(!r.join("usr/bin/foo").exists() && !r.join("usr/bin").exists());
        assert!(r.join("etc/foo.conf").exists(), "changed config kept: {notes:?}");
        assert!(env.installed().is_empty());
    }

    #[test]
    fn many_files_go_at_once() {
        let env = Env::new("many");
        let names: Vec<String> = (0..300).map(|i| format!("usr/share/m/{}/{i}", i % 7)).collect();
        let files: Vec<_> = names.iter().map(|n| (n.as_str(), Some("x"))).collect();
        env.install(&env.pkg("a/many-1", &tree(&files)), "a/many-1", None).unwrap();
        assert!(names.iter().all(|n| env.root.join(n).exists()));
        fs::write(env.root.join("usr/share/m/3/mine"), "").unwrap();
        let mut owners = Owners::load(&env.root, &env.installed()).unwrap();
        remove(&env.root, &env.find("a/many-1"), &mut owners, &Scripts::none()).unwrap();
        let left: Vec<_> = fs::read_dir(env.root.join("usr/share/m")).unwrap().map(|d| d.unwrap().file_name()).collect();
        assert_eq!(left, ["3"]);
        assert_eq!(fs::read_dir(env.root.join("usr/share/m/3")).unwrap().count(), 1);
    }

    #[test]
    fn owners_go_by_name() {
        use std::os::unix::fs::PermissionsExt;
        if !crate::gpkg::is_root() {
            return;
        }
        let env = Env::new("names");
        let (stage, helper) = (env.dir.join("stage"), env.dir.join("stage/image/helper"));
        fs::create_dir_all(stage.join("image")).unwrap();
        fs::write(&helper, "x").unwrap();
        fs::write(stage.join("image/other"), "x").unwrap();
        lchown(&helper, Some(0), Some(18)).unwrap();
        lchown(stage.join("image/other"), Some(77), Some(0)).unwrap();
        fs::set_permissions(&helper, fs::Permissions::from_mode(0o4110)).unwrap();
        // Group 18 is another one here; user 77 has no account.
        fs::write(stage.join("ids"), "g 18 messagebus\nu 77 nobody-here\n").unwrap();
        fs::create_dir_all(env.root.join("etc")).unwrap();
        fs::write(env.root.join("etc/group"), "audio:x:18:\nmessagebus:x:101:\n").unwrap();
        let mut tree = Vec::new();
        walk(&stage.join("image"), "", &mut tree).unwrap();
        assert!(own_by_name(&env.root, &stage, &tree).unwrap());
        let m = fs::metadata(&helper).unwrap();
        assert_eq!((m.uid(), m.gid(), m.mode() & 0o7777), (0, 101, 0o4110));
        assert_eq!(fs::metadata(stage.join("image/other")).unwrap().uid(), 77);
    }

    #[test]
    fn collisions_stop_the_install() {
        let env = Env::new("collide");
        let a = env.pkg("app-misc/a-1", &[("usr", D, 0), ("usr/bin", D, 0), ("usr/bin/tool", Some("a"), 0o755)]);
        env.install(&a, "app-misc/a-1", None).unwrap();
        let b = env.pkg("app-misc/b-1", &[("usr", D, 0), ("usr/bin", D, 0), ("usr/bin/tool", Some("b"), 0o755)]);
        let e = env.install(&b, "app-misc/b-1", None).unwrap_err().to_string();
        assert!(e.contains("/usr/bin/tool: belongs to app-misc/a-1"), "{e}");
        assert!(e.contains("sudo yoi remove app-misc/a") && !e.contains("yoi hold"), "{e}");
        assert_eq!(fs::read_to_string(env.root.join("usr/bin/tool")).unwrap(), "a");
        assert_eq!(env.installed().len(), 1);
        // The wrong package for the index entry is refused too.
        assert!(env.install(&a, "app-misc/zzz-1", None).is_err());
    }

    #[test]
    fn a_copy_keeps_owner_mode_and_date() {
        use std::os::unix::fs::PermissionsExt;
        // Used when /var and /usr are on two file systems.
        let env = Env::new("copy");
        let (from, to) = (env.dir.join("from"), env.dir.join("to"));
        fs::write(&from, "x").unwrap();
        if gpkg::is_root() {
            lchown(&from, Some(1234), Some(99)).unwrap();
        }
        fs::set_permissions(&from, fs::Permissions::from_mode(0o4750)).unwrap();
        let old = std::time::UNIX_EPOCH + std::time::Duration::from_secs(1_500_000_000);
        fs::File::open(&from).unwrap().set_modified(old).unwrap();
        copy_whole(&from, &to).unwrap();
        let (a, b) = (fs::metadata(&from).unwrap(), fs::metadata(&to).unwrap());
        assert_eq!((a.uid(), a.gid(), a.mode(), a.mtime()), (b.uid(), b.gid(), b.mode(), b.mtime()));
    }

    #[test]
    fn an_interrupted_install_is_not_installed() {
        let env = Env::new("unfinished");
        let a = env.pkg("app-misc/a-1", &[("usr", D, 0), ("usr/a", Some("a"), 0o644)]);
        // What a kill leaves while pkg_preinst runs.
        let dir = env.root.join("var/db/pkg/app-misc/a-1");
        fs::create_dir_all(&dir).unwrap();
        fs::write(dir.join(vdb::UNFINISHED), "").unwrap();
        fs::write(dir.join("SLOT"), "0\n").unwrap();
        assert!(env.installed().is_empty());
        env.install(&a, "app-misc/a-1", None).unwrap();
        assert!(!dir.join(vdb::UNFINISHED).exists() && dir.join("CONTENTS").exists());
    }

    #[test]
    fn shared_directories_stay() {
        let env = Env::new("shared");
        let a = env.pkg("app-misc/a-1", &[("usr", D, 0), ("usr/share", D, 0), ("usr/share/a", Some("a"), 0o644)]);
        let b = env.pkg("app-misc/b-1", &[("usr", D, 0), ("usr/share", D, 0), ("usr/share/b", Some("b"), 0o644)]);
        env.install(&a, "app-misc/a-1", None).unwrap();
        env.install(&b, "app-misc/b-1", None).unwrap();
        let mut owners = Owners::load(&env.root, &env.installed()).unwrap();
        remove(&env.root, &env.find("app-misc/a-1"), &mut owners, &Scripts::none()).unwrap();
        assert!(env.root.join("usr/share/b").exists());
        assert!(!env.root.join("usr/share/a").exists());
    }

    #[test]
    fn scripts_run_in_portage_order() {
        use std::os::unix::fs::PermissionsExt;
        let env = Env::new("scripts");
        let log = env.dir.join("calls.log");
        let fake = env.dir.join("ebuild");
        fs::write(
            &fake,
            format!(
                "#!/bin/sh\nbase=${{1##*/}}\necho \"$2 $base $ROOT\" >> '{}'\n\
                 [ \"$2\" != preinst ] || [ -d \"$PORTAGE_TMPDIR\"/portage/*/\"${{base%.ebuild}}\"/image/usr ] || exit 1\n\
                 [ \"$2\" != postrm ]\n",
                log.display()
            ),
        )
        .unwrap();
        fs::set_permissions(&fake, fs::Permissions::from_mode(0o755)).unwrap();
        let scripts = Scripts::with(fake);
        let pkg = |cat: &str, pf: &str, phases: &str, ebuild: bool| {
            let out = env.dir.join(format!("{pf}.gpkg.tar"));
            let eb = format!("{pf}.ebuild");
            let cat = format!("{cat}\n");
            let mut meta = vec![("CATEGORY", cat.as_str()), ("PF", pf), ("SLOT", "0\n"), ("DEFINED_PHASES", phases)];
            if ebuild {
                meta.push((eb.as_str(), "EAPI=8\n"));
            }
            let file = format!("usr/{cat}");
            build::gpkg(&out, pf, &meta, &[("usr", D, 0), (file.trim(), Some(pf), 0o644)]);
            out
        };
        let run = |p: &Path, cpv: &str, old: Option<&Installed>| {
            let mut owners = Owners::load(&env.root, &env.installed()).unwrap();
            let mut entry = crate::index::Pkg::default();
            entry.set("CPV", cpv);
            let mut notes = install(&env.root, p, &entry, old, &mut owners, &scripts, None).unwrap();
            scripts.wait(&mut notes);
            notes
        };
        let root = format!("{}/", env.root.display());

        let notes = run(&pkg("app-misc", "foo-1", "postinst prerm postrm\n", true), "app-misc/foo-1", None);
        assert!(notes.is_empty(), "{notes:?}");
        let old = env.find("app-misc/foo-1");
        let notes = run(&pkg("app-misc", "foo-2", "preinst postinst prerm\n", true), "app-misc/foo-2", Some(&old));
        let mut owners = Owners::load(&env.root, &env.installed()).unwrap();
        let notes2 = remove(&env.root, &env.find("app-misc/foo-2"), &mut owners, &scripts).unwrap();
        let calls = fs::read_to_string(&log).unwrap();
        let want: Vec<String> = [
            "postinst foo-1.ebuild", // fresh install
            "preinst foo-2.ebuild",  // upgrade: new preinst, old prerm and postrm, new postinst
            "prerm foo-1.ebuild",
            "postrm foo-1.ebuild",
            "postinst foo-2.ebuild",
            "prerm foo-2.ebuild",    // removal: foo-2 defines no postrm
        ]
        .iter()
        .map(|c| format!("{c} {root}"))
        .collect();
        assert_eq!(calls.lines().collect::<Vec<_>>(), want);
        assert_eq!(notes, ["app-misc/foo-1: pkg_postrm failed (exit status: 1)"]);
        assert!(notes2.is_empty(), "{notes2:?}");

        // A fresh install runs preinst too (acct-group creates its group there).
        let _ = fs::remove_file(&log);
        let notes = run(&pkg("acct-group", "seat-1", "preinst postinst\n", true), "acct-group/seat-1", None);
        assert!(notes.is_empty(), "{notes:?}");
        let calls = fs::read_to_string(&log).unwrap();
        assert_eq!(calls.lines().collect::<Vec<_>>(), [format!("preinst seat-1.ebuild {root}"), format!("postinst seat-1.ebuild {root}")]);

        // A package without its ebuild cannot run scripts: noted, installed.
        let notes = run(&pkg("app-misc", "bar-1", "postinst\n", false), "app-misc/bar-1", None);
        assert!(notes.iter().any(|n| n.contains("bar-1.ebuild missing")), "{notes:?}");
        assert!(env.root.join("var/db/pkg/app-misc/bar-1").is_dir());
    }

    /// `dir/file` paths with their directories.
    fn tree<'a>(files: &[(&'a str, Option<&'a str>)]) -> Vec<(&'a str, Option<&'a str>, u32)> {
        let mut out: Vec<(&str, Option<&str>, u32)> = Vec::new();
        for (path, content) in files {
            for (i, _) in path.match_indices('/') {
                if !out.iter().any(|(p, _, _)| *p == &path[..i]) {
                    out.push((&path[..i], None, 0));
                }
            }
            out.push((path, *content, 0o644));
        }
        out
    }

    #[test]
    fn a_file_name_cannot_claim_other_files() {
        let env = Env::new("names");
        for f in [("usr/a\nobj /usr/victim 0 0", "x"), ("usr/l", "-> x\nobj /usr/victim 0 0"), ("usr/a -> b", "-> c")] {
            let p = env.pkg("app-misc/a-1", &tree(&[(f.0, Some(f.1))]));
            let e = env.install(&p, "app-misc/a-1", None).unwrap_err().to_string();
            assert!(e.contains("file name not supported"), "{e}");
            assert!(env.installed().is_empty() && !env.root.join("usr").exists());
        }
        let p = env.pkg("app-misc/a-1", &tree(&[("usr/a file", Some("x")), ("usr/a link", Some("-> a file"))]));
        env.install(&p, "app-misc/a-1", None).unwrap();
    }

    #[test]
    fn unpacked_files_are_out_of_reach_of_users() {
        let env = Env::new("private");
        let p = env.pkg("app-misc/a-1", &tree(&[("usr/a", Some("x"))]));
        unpack(&env.root, &p, "app-misc/a-1").unwrap();
        assert!(stage_dir(&env.root, "app-misc/a-1").starts_with(env.root.join("var/cache/yoi")));
        assert_eq!(fs::metadata(stage_root(&env.root)).unwrap().mode() & 0o777, 0o700);
    }

    /// Scripts::with a fake `ebuild` that runs `body` after logging the phase.
    fn fake_scripts(env: &Env, body: &str) -> (Scripts, PathBuf) {
        use std::os::unix::fs::PermissionsExt;
        let log = env.dir.join("calls.log");
        let bin = env.dir.join("fake");
        fs::create_dir_all(&bin).unwrap();
        for (name, text) in [("ebuild", format!("echo \"$2\" >> '{0}'\nlog='{0}'\n{body}", log.display())),
                             ("env-update", format!("echo \"env-update $ROOT\" >> '{}'", log.display()))] {
            fs::write(bin.join(name), format!("#!/bin/sh\n{text}\n")).unwrap();
            fs::set_permissions(bin.join(name), fs::Permissions::from_mode(0o755)).unwrap();
        }
        (Scripts::with(bin.join("ebuild")), log)
    }

    fn with_scripts(env: &Env, cpv: &str, ebuild: &str, files: &[(&str, Option<&str>)], scripts: &Scripts) -> io::Result<Notes> {
        let (cat, pf) = cpv.split_once('/').unwrap();
        let out = env.dir.join("s.gpkg.tar");
        let name = format!("{pf}.ebuild");
        let meta = [("CATEGORY", cat), ("PF", pf), ("SLOT", "0\n"), (&name, ebuild),
                    ("DEFINED_PHASES", "preinst postinst prerm postrm\n")];
        build::gpkg(&out, pf, &meta, &tree(files));
        let installed = env.installed();
        let mut owners = Owners::load(&env.root, &installed).unwrap();
        let mut entry = crate::index::Pkg::default();
        entry.set("CPV", cpv);
        install(&env.root, &out, &entry, installed.first(), &mut owners, scripts, None).inspect(|_| scripts.wait(&mut Notes::new()))
    }

    #[test]
    fn scripts_get_what_portage_gives_them() {
        let env = Env::new("script-env");
        // ${T} is under PORTAGE_TMPDIR; the group of the process is its own.
        let (scripts, log) = fake_scripts(&env, r#"case $2 in
            preinst) echo "kept, not $YOI_REPLACING" > "$PORTAGE_TMPDIR/t" ;;
            postinst) cat "$PORTAGE_TMPDIR/t" >> "$log"; echo "for $YOI_REPLACING" >> "$log" ;;
            prerm|postrm) echo "by $REPLACED_BY_VERSION" >> "$log" ;;
            esac
            [ "$(cut -d' ' -f5 /proc/$$/stat)" = $$ ] || echo "in the group of yoi" >> "$log""#);
        let take = || {
            let text = fs::read_to_string(&log).unwrap();
            fs::remove_file(&log).unwrap();
            text.lines().map(str::to_string).collect::<Vec<_>>()
        };
        let update = format!("env-update {}/", env.root.display());
        with_scripts(&env, "a/foo-1", "", &[("etc/env.d/50foo", Some("PATH=/opt\n"))], &scripts).unwrap();
        assert_eq!(take(), ["preinst", &update, "postinst", "kept, not ", "for "]);
        with_scripts(&env, "a/foo-2", "", &[("usr/foo", Some("x"))], &scripts).unwrap();
        assert_eq!(take(), ["preinst", "prerm", "by 2", "postrm", "by 2", &update, "postinst", "kept, not 1", "for 1"]);
        let mut owners = Owners::load(&env.root, &env.installed()).unwrap();
        remove(&env.root, &env.find("a/foo-2"), &mut owners, &scripts).unwrap();
        assert_eq!(take(), ["prerm", "by ", "postrm", "by "]);
    }

    /// The order of the postinsts, and which of them make the initramfs.
    #[test]
    fn one_initramfs_for_a_transaction() {
        let env = Env::new("initramfs");
        let (scripts, log) = fake_scripts(&env, "echo \"$(basename \"$1\" .ebuild) ${YOI_INITRAMFS:-now}\" >> \"$log\"");
        let firmware = "pkg_postinst () \n{ \n    dist-kernel_reinstall_initramfs \"${KV_DIR}\" \"${KV_FULL}\" --all\n}\n";
        let module = "pkg_postinst () \n{ \n    linux-mod-r1_pkg_postinst\n}\n";
        let kernel = "pkg_postinst () \n{ \n    x\n}\nkernel-install_install_all () \n{ \n    x\n}\n";
        let add = |pf: &str, script: &str, flags: &str| {
            let dir = env.root.join("var/db/pkg/sys-kernel").join(pf);
            fs::create_dir_all(&dir).unwrap();
            let saved = format!("declare -x USE=\"{flags}\"\n{script}");
            let text = std::process::Command::new("sh").args(["-c", "printf %s \"$1\" | bzip2", "sh", &saved]).output().unwrap().stdout;
            for (name, text) in [("environment.bz2", text), ("INHERITED", b"toolchain-funcs dist-kernel-utils\n".to_vec()),
                                 ("DEFINED_PHASES", b"postinst\n".to_vec()), (&format!("{pf}.ebuild"), Vec::new())] {
                fs::write(dir.join(name), text).unwrap();
            }
            scripts.postinst(&env.root, &dir, None, None, Some("0"), &mut Notes::new());
        };
        let made = || {
            assert!(scripts.finish(&env.root).0.is_empty());
            let text = fs::read_to_string(&log).unwrap_or_default();
            let _ = fs::remove_file(&log);
            text.lines().filter(|l| *l != "postinst").map(str::to_string).collect::<Vec<_>>()
        };
        let on = "dist-kernel initramfs";
        add("kernel-2", kernel, "initramfs");
        add("firmware-1", firmware, on);
        add("microcode-1", firmware, on);
        add("module-1", module, on);
        assert_eq!(made(), ["module-1 later", "firmware-1 later", "microcode-1 later", "kernel-2 now"]);
        add("firmware-1", firmware, on);
        add("microcode-1", firmware, on);
        assert_eq!(made(), ["firmware-1 later", "microcode-1 now"]);
        // A module may be one that the initramfs does not have.
        add("module-1", module, on);
        add("module-2", module, on);
        assert_eq!(made(), ["module-1 now", "module-2 now"]);
        // Does not make one: the module's must not wait for it.
        add("module-1", module, on);
        add("firmware-1", firmware, "dist-kernel");
        assert_eq!(made(), ["firmware-1 now", "module-1 now"]);
    }

    #[test]
    fn a_failing_preinst_stops_the_install() {
        let env = Env::new("preinst");
        let (scripts, _) = fake_scripts(&env, "[ $2 != preinst ] || ! grep -q refuse \"$1\"");
        with_scripts(&env, "a/foo-1", "", &[("usr/foo", Some("1"))], &scripts).unwrap();
        // Another build of the same version runs its own preinst too.
        for cpv in ["a/foo-1", "a/foo-2"] {
            let e = with_scripts(&env, cpv, "refuse", &[("usr/foo", Some("2"))], &scripts).unwrap_err().to_string();
            assert!(e.contains("pkg_preinst failed"), "{e}");
            assert_eq!(fs::read_to_string(env.root.join("usr/foo")).unwrap(), "1");
            assert_eq!(env.installed().len(), 1);
            assert_eq!(fs::read_to_string(env.find("a/foo-1").dir.join("foo-1.ebuild")).unwrap(), "");
        }
        with_scripts(&env, "a/foo-1", "new", &[("usr/foo", Some("2"))], &scripts).unwrap();
        assert_eq!(fs::read_to_string(env.find("a/foo-1").dir.join("foo-1.ebuild")).unwrap(), "new");
        assert_eq!(fs::read_to_string(env.root.join("usr/foo")).unwrap(), "2");
    }

    #[test]
    fn a_path_may_become_another_kind_of_file() {
        let env = Env::new("kinds");
        let r = &env.root;
        let v1 = env.pkg("a/foo-1", &tree(&[("usr/f2d", Some("x")), ("usr/d2f/in", Some("x")), ("usr/d2l/in", Some("x")),
            ("usr/l2d", Some("-> nowhere")), ("usr/mine/in", Some("x"))]));
        env.install(&v1, "a/foo-1", None).unwrap();
        fs::write(r.join("usr/mine/of the user"), "keep").unwrap();
        let v2 = env.pkg("a/foo-2", &tree(&[("usr/f2d/in", Some("y")), ("usr/d2f", Some("y")), ("usr/new/in", Some("y")),
            ("usr/d2l", Some("-> new")), ("usr/l2d/in", Some("y")), ("usr/mine", Some("y"))]));
        let old = env.find("a/foo-1");
        let notes = env.install(&v2, "a/foo-2", Some(&old)).unwrap();
        for f in ["usr/f2d/in", "usr/d2f", "usr/d2l/in", "usr/l2d/in", "usr/mine"] {
            assert_eq!(fs::read_to_string(r.join(f)).unwrap(), "y", "{f}");
        }
        assert_eq!(fs::read_to_string(r.join("usr/mine.backup.0000/of the user")).unwrap(), "keep");
        assert!(notes.iter().any(|n| n.contains("/usr/mine was in the way")), "{notes:?}");
        // A directory with files of another package is not replaced.
        let b = env.pkg("a/b-1", &tree(&[("usr/new/b", Some("b"))]));
        env.install(&b, "a/b-1", None).unwrap();
        let v3 = env.pkg("a/foo-3", &tree(&[("usr/new", Some("z"))]));
        let old = env.find("a/foo-2");
        let e = env.install(&v3, "a/foo-3", Some(&old)).unwrap_err().to_string();
        assert!(e.contains("/usr/new: a directory of"), "{e}");
        assert_eq!(fs::read_to_string(r.join("usr/new/in")).unwrap(), "y");
    }

    #[test]
    fn the_last_of_two_owners_deletes_the_file() {
        let env = Env::new("contested");
        // A stop between the new entry and the end of the old one.
        let v1 = env.pkg("a/foo-1", &tree(&[("usr/foo", Some("1"))]));
        env.install(&v1, "a/foo-1", None).unwrap();
        let (one, two) = (env.find("a/foo-1").dir, env.root.join("var/db/pkg/a/foo-2"));
        fs::create_dir(&two).unwrap();
        for f in ["SLOT", "CONTENTS", "COUNTER"] {
            fs::copy(one.join(f), two.join(f)).unwrap();
        }
        let mut owners = Owners::load(&env.root, &env.installed()).unwrap();
        remove(&env.root, &env.find("a/foo-1"), &mut owners, &Scripts::none()).unwrap();
        assert!(env.root.join("usr/foo").exists());
        remove(&env.root, &env.find("a/foo-2"), &mut owners, &Scripts::none()).unwrap();
        assert!(!env.root.join("usr/foo").exists());
    }

    #[test]
    fn another_build_takes_the_place_of_the_entry() {
        let env = Env::new("swap");
        let (a, b) = (env.dir.join("a"), env.dir.join("b"));
        fs::create_dir_all(a.join("1")).unwrap();
        fs::create_dir_all(b.join("2")).unwrap();
        // Never a moment without the entry; not possible on overlayfs.
        assert!(swap(&a, &b));
        assert!(a.join("2").exists() && b.join("1").exists());
        assert!(!swap(&a, &env.dir.join("missing")));
    }

    #[test]
    fn var_on_another_file_system() {
        let env = Env::new("var");
        let shm = PathBuf::from(format!("/dev/shm/yoi2-var-{}", std::process::id()));
        if fs::create_dir(&shm).is_err() || fs::metadata(&shm).unwrap().dev() == fs::metadata(&env.dir).unwrap().dev() {
            let _ = fs::remove_dir(&shm);
            eprintln!("no second file system: not tested");
            return;
        }
        fs::create_dir_all(env.root.join("var")).unwrap();
        fs::create_dir_all(env.root.join("usr/bin/.yoi-new-1/full")).unwrap();
        std::os::unix::fs::symlink(&shm, env.root.join("var/cache")).unwrap();
        let p = env.pkg("a/foo-1", &tree(&[("usr/bin/a", Some("a")), ("usr/bin/b", Some("-> a"))]));
        // The second file cannot be written: nothing has changed.
        assert!(env.install(&p, "a/foo-1", None).is_err());
        let left: Vec<_> = fs::read_dir(env.root.join("usr/bin")).unwrap().map(|e| e.unwrap().file_name()).collect();
        assert_eq!(left, [".yoi-new-1"]);
        assert!(env.installed().is_empty());
        fs::remove_dir_all(env.root.join("usr/bin/.yoi-new-1")).unwrap();

        unpack(&env.root, &p, "a/foo-1").unwrap();
        let image = stage_dir(&env.root, "a/foo-1").join("image");
        fs::hard_link(image.join("usr/bin/a"), image.join("usr/bin/c")).unwrap();
        let files = Image::read(&image, &Image::default(), &HashMap::new()).unwrap();
        let mut owners = Owners::load(&env.root, &[]).unwrap();
        let mut entry = crate::index::Pkg::default();
        entry.set("CPV", "a/foo-1");
        install(&env.root, &p, &entry, None, &mut owners, &Scripts::none(), Some(files)).unwrap();
        fs::remove_dir_all(&shm).unwrap();
        let m = |f: &str| fs::symlink_metadata(env.root.join(f)).unwrap();
        assert_eq!(m("usr/bin/a").ino(), m("usr/bin/c").ino());
        assert_eq!(m("usr/bin/b").mtime(), 1_700_000_000);
        assert_eq!(fs::read_dir(env.root.join("usr/bin")).unwrap().count(), 3);
    }

    #[test]
    fn a_deleted_configuration_file_stays_deleted() {
        let env = Env::new("deleted");
        let conf = env.root.join("etc/foo.conf");
        let v = |n: u32, text| env.pkg(&format!("a/foo-{n}"), &tree(&[("etc/foo.conf", Some(text))]));
        env.install(&v(1, "a"), "a/foo-1", None).unwrap();
        fs::remove_file(&conf).unwrap();
        env.install(&v(2, "a"), "a/foo-2", Some(&env.find("a/foo-1"))).unwrap();
        assert_eq!(fs::read_dir(env.root.join("etc")).unwrap().count(), 0);
        let notes = env.install(&v(3, "b"), "a/foo-3", Some(&env.find("a/foo-2"))).unwrap();
        assert!(!conf.exists() && env.root.join("etc/._cfg0000_foo.conf").exists());
        assert!(notes[0].contains("you deleted it"), "{notes:?}");
        // `yoi --reinstall install foo` brings it back.
        let mut owners = Owners::load(&env.root, &env.installed()).unwrap();
        owners.restore = true;
        let mut entry = crate::index::Pkg::default();
        entry.set("CPV", "a/foo-3");
        install(&env.root, &v(3, "b"), &entry, Some(&env.find("a/foo-3")), &mut owners, &Scripts::none(), None).unwrap();
        assert!(conf.exists());
    }

    #[test]
    fn what_is_configuration() {
        let env = Env::new("protect");
        fs::create_dir_all(env.root.join("etc/yoi/make.conf")).unwrap();
        fs::create_dir_all(env.root.join("etc/env.d")).unwrap();
        fs::write(env.root.join("etc/env.d/50x"), "CONFIG_PROTECT_MASK=\"/etc/mask\"\nCONFIG_PROTECT='/usr/x'\n").unwrap();
        let conf = "# CONFIG_PROTECT=\"/no\"\nUSE=\"a\n  CONFIG_PROTECT=/no2 b\"\nCONFIG_PROTECT=\"${CONFIG_PROTECT} /opt/a\n  /etc/mask/in \\\n /srv -/usr/x\"\n";
        fs::write(env.root.join("etc/yoi/make.conf/10"), conf).unwrap();
        let o = Owners::load(&env.root, &[]).unwrap();
        for f in ["/etc/a", "/opt/a/b", "/srv", "/etc/mask/in/b"] {
            assert!(o.protected(f), "{f}");
        }
        for f in ["/etc/mask/a", "/usr/x/a", "/no", "/no2/a", "/opt/ab"] {
            assert!(!o.protected(f), "{f}");
        }
    }

    #[test]
    fn old_libraries_stay_while_they_are_used() {
        let env = Env::new("libs");
        let lib = |f: &str| env.root.join("usr/lib64").join(f);
        let v1 = env.pkg("a/lib-1", &tree(&[("usr/lib64/libx.so.1.0", Some("1")), ("usr/lib64/libx.so.1", Some("-> libx.so.1.0")),
            ("usr/lib64/liby.so.1", Some("1")), ("usr/lib64/other", Some("1"))]));
        env.install(&v1, "a/lib-1", None).unwrap();
        env.install(&env.pkg("a/user-1", &[]), "a/user-1", None).unwrap();
        fs::write(env.find("a/user-1").dir.join("REQUIRES"), "x86_64: libx.so.1 libc.so.6\n").unwrap();
        let installed = env.installed();
        let mut owners = Owners::load(&env.root, &installed).unwrap();
        let mut entry = crate::index::Pkg::default();
        entry.set("CPV", "a/lib-2");
        let v2 = env.pkg("a/lib-2", &tree(&[("usr/lib64/libx.so.2", Some("2"))]));
        install(&env.root, &v2, &entry, Some(&env.find("a/lib-1")), &mut owners, &Scripts::none(), None).unwrap();
        // The programs that use them may still come in this transaction.
        assert!(lib("libx.so.1").exists() && lib("liby.so.1").exists() && !lib("other").exists());
        let notes = drop_old_libs(&env.root, &mut owners).unwrap();
        assert!(lib("libx.so.1").exists() && !lib("liby.so.1").exists());
        assert_eq!(notes.len(), 2, "{notes:?}");
    }

    #[test]
    fn two_paths_that_are_one_file_are_refused() {
        // app: /usr/bin/x and its compat link /bin/x, where /bin is /usr/bin.
        let env = Env::new("one-file");
        fs::create_dir_all(env.root.join("usr/bin")).unwrap();
        std::os::unix::fs::symlink("usr/bin", env.root.join("bin")).unwrap();
        let p = env.pkg("a/x-1", &tree(&[("bin/x", Some("-> /usr/bin/x")), ("usr/bin/x", Some("program"))]));
        let e = env.install(&p, "a/x-1", None).unwrap_err().to_string();
        assert!(e.contains("/usr/bin/x: is /bin/x on this system"), "{e}");
    }
}
