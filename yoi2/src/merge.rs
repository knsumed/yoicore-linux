// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! Installing a binary package into a root and removing one, as Portage
//! does: file collisions against other packages, configuration files kept
//! under /etc (`._cfg0000_` copies), CONTENTS and vdb entries written last.

use crate::gpkg;
use crate::scripts::Scripts;
use crate::vdb::{self, Entry, Installed};
use md5::{Digest, Md5};
use std::collections::{HashMap, HashSet};
use std::fs;
use std::io::{self, Read};
use std::os::unix::fs::{lchown, MetadataExt};
use std::path::{Path, PathBuf};

fn err(msg: String) -> io::Error {
    io::Error::other(msg)
}

/// Where paths really are under a root. Directory links (/bin -> usr/bin) are
/// followed inside the root, so one file has one name whatever path a
/// package uses for it, and an absolute link never leaves `--root`.
pub struct Real<'a> {
    root: &'a Path,
    dirs: HashMap<String, String>,
}

impl<'a> Real<'a> {
    pub fn new(root: &'a Path) -> Real<'a> {
        Real { root, dirs: HashMap::new() }
    }

    /// `path` with its parent directories resolved; its last part is kept.
    pub fn file(&mut self, path: &str) -> String {
        let (parent, name) = path.rsplit_once('/').unwrap_or(("", path));
        format!("{}/{name}", self.dir(parent, 0))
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
    files: HashMap<String, String>,
    /// Files that two packages list: a file that moved from one to the other
    /// in an interrupted update. Never deleted.
    contested: HashSet<String>,
    dirs: HashMap<String, u32>,
    /// Packages this command replaces: the new ones may take their files.
    pub leaving: HashSet<String>,
    protect: Vec<String>,
    unprotect: Vec<String>,
}

impl Owners {
    pub fn load(root: &Path, installed: &[Installed]) -> io::Result<Owners> {
        let mut o = Owners {
            files: HashMap::new(),
            contested: HashSet::new(),
            dirs: HashMap::new(),
            leaving: HashSet::new(),
            // As the profile has it; packages add to both in /etc/env.d.
            protect: vec!["/etc".into()],
            unprotect: vec!["/etc/env.d".into()],
        };
        for e in fs::read_dir(root.join("etc/env.d")).into_iter().flatten().flatten() {
            for line in fs::read_to_string(e.path()).unwrap_or_default().lines() {
                let Some((k, v)) = line.split_once('=') else { continue };
                let list = match k {
                    "CONFIG_PROTECT" => &mut o.protect,
                    "CONFIG_PROTECT_MASK" => &mut o.unprotect,
                    _ => continue,
                };
                list.extend(v.trim_matches(['"', '\'']).split_whitespace().map(str::to_string));
            }
        }
        let mut real = Real::new(root);
        for i in installed {
            o.add(&mut real, &i.pkg.cpv, &i.contents()?);
        }
        Ok(o)
    }

    fn add(&mut self, real: &mut Real, cpv: &str, entries: &[Entry]) {
        let mut dirs = HashSet::new();
        for e in entries {
            match e {
                Entry::Dir(p) => {
                    dirs.insert(real.dir(p, 0));
                }
                _ => {
                    let path = real.file(e.path());
                    if self.files.get(&path).is_some_and(|o| o != cpv) {
                        self.contested.insert(path.clone());
                    }
                    self.files.insert(path, cpv.to_string());
                }
            }
        }
        for d in dirs {
            *self.dirs.entry(d).or_default() += 1;
        }
    }

    fn forget(&mut self, real: &mut Real, cpv: &str, entries: &[Entry]) {
        let mut dirs = HashSet::new();
        for e in entries {
            match e {
                Entry::Dir(p) => {
                    dirs.insert(real.dir(p, 0));
                }
                _ => {
                    let path = real.file(e.path());
                    if self.files.get(&path).is_some_and(|o| o == cpv) {
                        self.files.remove(&path);
                    }
                }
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
        self.files.get(path).map(String::as_str)
    }

    /// Whether `path` is configuration the user may have changed.
    pub fn protected(&self, path: &str) -> bool {
        let within = |list: &[String]| {
            list.iter().any(|d| path.strip_prefix(d.trim_end_matches('/')).is_some_and(|r| r.is_empty() || r.starts_with('/')))
        };
        within(&self.protect) && !within(&self.unprotect)
    }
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
        .map(|e| e.map(|e| e.file_name().to_string_lossy().into_owned()))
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

/// Moves a staged file into place; copies when the root is on another
/// file system than the staging directory.
fn place(from: &Path, to: &Path) -> io::Result<()> {
    match fs::rename(from, to) {
        Ok(()) => Ok(()),
        Err(e) if e.raw_os_error() == Some(18) => {
            // EXDEV: copy next to the target, then rename there.
            let tmp = to.with_file_name(format!(
                ".yoi-new-{}",
                to.file_name().unwrap_or_default().to_string_lossy()
            ));
            let _ = fs::remove_file(&tmp);
            copy_whole(from, &tmp).and_then(|()| fs::rename(&tmp, to)).inspect_err(|_| {
                let _ = fs::remove_file(&tmp);
            })
        }
        Err(e) => Err(e),
    }
}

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
        fs::File::open(to)?.set_modified(m.modified()?)?;
    }
    Ok(())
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
    root.join(format!("var/tmp/yoi/{}.{}", cpv.replace('/', "--"), std::process::id()))
}

/// Unpacks the image of `pkg` (the index's `cpv`) into its stage dir; safe
/// to run ahead of time and in parallel, the merge itself stays in order.
pub fn unpack(root: &Path, pkg: &Path, cpv: &str) -> io::Result<()> {
    let stage = stage_dir(root, cpv);
    let _ = fs::remove_dir_all(&stage);
    fs::create_dir_all(&stage)?;
    gpkg::unpack_image(pkg, &stage)
}

/// Installs one gpkg into `root`, replacing `old` (same package and slot);
/// `unpacked`: [`unpack`] already ran for it.
pub fn install(
    root: &Path,
    pkg: &Path,
    entry: &crate::index::Pkg,
    old: Option<&Installed>,
    owners: &mut Owners,
    scripts: &Scripts,
    unpacked: bool,
) -> io::Result<Notes> {
    let expect_cpv = entry.cpv.as_str();
    let mut notes = Notes::new();
    let meta = gpkg::read_metadata(pkg)?;
    let text = |k: &str| {
        meta.get(k).map(|v| String::from_utf8_lossy(v).trim().to_string()).unwrap_or_default()
    };
    let cpv = format!("{}/{}", text("CATEGORY"), text("PF"));
    if cpv != expect_cpv {
        return Err(err(format!("{}: holds {cpv}, the index says {expect_cpv}", pkg.display())));
    }
    let pf = text("PF");
    let stage = stage_dir(root, &cpv);
    let old_contents = old.map(Installed::contents).transpose()?.unwrap_or_default();
    let cat_dir = root.join(vdb::VDB).join(text("CATEGORY"));
    let dest = cat_dir.join(&pf);
    // Portage's own name for an unfinished entry: it ignores and cleans it.
    let tmp = cat_dir.join(format!("-MERGING-{pf}"));
    let preinst = text("DEFINED_PHASES").split_whitespace().any(|p| p == "preinst");
    if dest.join(vdb::UNFINISHED).exists() {
        fs::remove_dir_all(&dest)?; // left by an interrupted install
    }
    let mut early = false; // vdb entry made only so Portage finds the ebuild for preinst
    let result = (|| -> io::Result<Vec<Entry>> {
        if !unpacked {
            unpack(root, pkg, &cpv)?;
        }
        if preinst {
            // Portage runs an ebuild only from a repository or the vdb.
            if !dest.exists() {
                fs::create_dir_all(&dest)?;
                early = true;
                fs::write(dest.join(vdb::UNFINISHED), "")?;
                for (k, v) in &meta {
                    fs::write(dest.join(k), v)?;
                }
            }
            scripts.preinst(root, &dest, &stage.join("image"), &stage.join("portage-tmp"), &mut notes);
        }
        let image = stage.join("image");
        let mut tree = Vec::new();
        if image.exists() {
            walk(&image, "", &mut tree)?;
        }
        check_collisions(root, &tree, &cpv, old.map(|o| o.pkg.cpv.as_str()), owners, &mut notes)?;
        let contents = tree.iter().map(|(rel, m)| image_entry(&image, rel, m)).collect::<io::Result<Vec<_>>>()?;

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

        if let Some(o) = old {
            scripts.run(root, &o.dir, "prerm", &mut notes);
        }
        merge_files(root, &image, &tree, &contents, &old_contents, owners, &mut notes)?;
        if let Some(o) = old {
            // Files of the replaced version that the new one no longer has.
            let mut real = Real::new(root);
            let new: HashSet<String> = contents.iter().map(|e| real.file(e.path())).collect();
            let stale: Vec<Entry> =
                old_contents.iter().filter(|e| !new.contains(&real.file(e.path()))).cloned().collect();
            unmerge(root, &o.pkg.cpv, &stale, owners, &mut notes)?;
        }
        Ok(contents)
    })();
    let _ = fs::remove_dir_all(&stage);
    if result.is_err() {
        let _ = fs::remove_dir_all(&tmp);
        if early {
            let _ = fs::remove_dir_all(&dest);
        }
    }
    let contents = result?;

    // The new entry appears before the old one goes: stopped in between, the
    // package is still known.
    let old_dir = old.map(|o| &o.dir).filter(|d| d.exists());
    if old_dir == Some(&dest) {
        scripts.run(root, &dest, "postrm", &mut notes);
    }
    if dest.exists() {
        remove_entry(&dest)?;
    }
    fs::rename(&tmp, &dest)?;
    if let Some(d) = old_dir.filter(|d| **d != dest) {
        scripts.run(root, d, "postrm", &mut notes);
        remove_entry(d)?;
    }
    let mut real = Real::new(root);
    if let Some(o) = old {
        owners.forget(&mut real, &o.pkg.cpv, &old_contents);
    }
    owners.add(&mut real, &cpv, &contents);

    scripts.run(root, &dest, "postinst", &mut notes);
    Ok(notes)
}

/// Removes a vdb entry in one step: never a half-deleted one.
fn remove_entry(dir: &Path) -> io::Result<()> {
    let name = dir.file_name().unwrap_or_default().to_string_lossy();
    let gone = dir.with_file_name(format!("-MERGING-old-{name}"));
    let _ = fs::remove_dir_all(&gone);
    fs::rename(dir, &gone)?;
    fs::remove_dir_all(gone)
}

/// The CONTENTS entry of a file of the unpacked image.
fn image_entry(image: &Path, rel: &str, m: &fs::Metadata) -> io::Result<Entry> {
    let from = under(image, rel);
    let (path, mtime) = (rel.to_string(), m.mtime().to_string());
    Ok(if m.is_dir() {
        Entry::Dir(path)
    } else if m.file_type().is_symlink() {
        Entry::Sym { path, target: fs::read_link(&from)?.to_string_lossy().into_owned(), mtime }
    } else {
        Entry::Obj { path, md5: md5_file(&from)?, mtime }
    })
}

/// Refuses the package if it would overwrite another one's files; run
/// before anything is touched.
fn check_collisions(
    root: &Path,
    tree: &[(String, fs::Metadata)],
    cpv: &str,
    old_cpv: Option<&str>,
    owners: &Owners,
    notes: &mut Notes,
) -> io::Result<()> {
    let mut real = Real::new(root);
    let mut collisions = Vec::new();
    for (rel, m) in tree {
        let path = real.file(rel);
        let Ok(have) = fs::symlink_metadata(under(root, &path)) else { continue };
        if m.is_dir() {
            if !have.is_dir() && !under(root, &real.dir(rel, 0)).is_dir() {
                collisions.push(format!("{rel}: a file is in the way of a directory"));
            }
            continue;
        }
        if have.is_dir() {
            collisions.push(format!("{rel}: a directory is in the way of a file"));
            continue;
        }
        match owners.owner(&path) {
            Some(o) if o == cpv || Some(o) == old_cpv || owners.leaving.contains(o) => {}
            Some(o) => collisions.push(format!("{rel}: belongs to {o}")),
            None if owners.protected(rel) => {}
            None => notes.push(format!("{cpv}: replaced the unowned file {rel}")),
        }
    }
    if collisions.is_empty() {
        return Ok(());
    }
    let n = collisions.len();
    collisions.truncate(10);
    Err(err(format!("{cpv}: {n} file collision(s), not installed:\n  {}", collisions.join("\n  "))))
}

/// Moves the files of the image (`contents` describes `tree`, in the same
/// order) into the root.
fn merge_files(
    root: &Path,
    image: &Path,
    tree: &[(String, fs::Metadata)],
    contents: &[Entry],
    old_entries: &[Entry],
    owners: &Owners,
    notes: &mut Notes,
) -> io::Result<()> {
    let old: HashMap<&str, &Entry> = old_entries.iter().map(|e| (e.path(), e)).collect();
    let mut real = Real::new(root);
    for ((rel, m), new) in tree.iter().zip(contents) {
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
        if owners.protected(rel) && fs::symlink_metadata(&target).is_ok() {
            let old = old.get(rel.as_str());
            let mine = !same(new, &target)? && !old.map_or(Ok(false), |o| same(o, &target))?;
            if mine {
                if old.is_some_and(|o| same_entry(o, new)) {
                    continue; // the package's own version did not change
                }
                dest = cfg_name(&target, new)?;
                notes.push(format!("{rel}: you changed it; the new version is {}", dest.display()));
            }
        }
        place(&under(image, rel), &dest)?;
    }
    Ok(())
}

/// Removes the files of `entries` that still belong to `cpv`.
fn unmerge(
    root: &Path,
    cpv: &str,
    entries: &[Entry],
    owners: &Owners,
    notes: &mut Notes,
) -> io::Result<()> {
    let mut real = Real::new(root);
    let mut sorted: Vec<&Entry> = entries.iter().collect();
    // Deepest paths first, so directories are empty when we reach them.
    sorted.sort_by(|a, b| b.path().cmp(a.path()));
    for e in sorted {
        let path = real.file(e.path());
        let target = under(root, &path);
        if let Entry::Dir(d) = e {
            if owners.dirs.get(&real.dir(d, 0)).copied().unwrap_or(0) <= 1 {
                // Fails when not empty: other files live there.
                let _ = fs::remove_dir(&target);
            }
            continue;
        }
        if owners.owner(&path).is_some_and(|o| o != cpv) || owners.contested.contains(&path) {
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
        remove_if_present(&target)?;
    }
    Ok(())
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
    scripts.run(root, &inst.dir, "prerm", &mut notes);
    unmerge(root, &inst.pkg.cpv, &entries, owners, &mut notes)?;
    owners.forget(&mut Real::new(root), &inst.pkg.cpv, &entries);
    scripts.run(root, &inst.dir, "postrm", &mut notes);
    remove_entry(&inst.dir)?;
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
            install(&self.root, pkg, &entry, old, &mut owners, &Scripts::none(), false)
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
    fn collisions_stop_the_install() {
        let env = Env::new("collide");
        let a = env.pkg("app-misc/a-1", &[("usr", D, 0), ("usr/bin", D, 0), ("usr/bin/tool", Some("a"), 0o755)]);
        env.install(&a, "app-misc/a-1", None).unwrap();
        let b = env.pkg("app-misc/b-1", &[("usr", D, 0), ("usr/bin", D, 0), ("usr/bin/tool", Some("b"), 0o755)]);
        let e = env.install(&b, "app-misc/b-1", None).unwrap_err().to_string();
        assert!(e.contains("/usr/bin/tool: belongs to app-misc/a-1"), "{e}");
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
            install(&env.root, p, &entry, old, &mut owners, &scripts, false).unwrap()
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
}
