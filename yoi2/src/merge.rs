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

/// Who owns which path, read from every CONTENTS file once per command.
pub struct Owners {
    files: HashMap<String, String>,
    dirs: HashMap<String, u32>,
}

impl Owners {
    pub fn load(installed: &[Installed]) -> io::Result<Owners> {
        let mut o = Owners { files: HashMap::new(), dirs: HashMap::new() };
        for i in installed {
            o.add(&i.pkg.cpv, &i.contents()?);
        }
        Ok(o)
    }

    fn add(&mut self, cpv: &str, entries: &[Entry]) {
        for e in entries {
            match e {
                Entry::Dir(p) => *self.dirs.entry(p.clone()).or_default() += 1,
                _ => {
                    self.files.insert(e.path().to_string(), cpv.to_string());
                }
            }
        }
    }

    fn forget(&mut self, cpv: &str, entries: &[Entry]) {
        for e in entries {
            match e {
                Entry::Dir(p) => {
                    if let Some(n) = self.dirs.get_mut(p) {
                        *n = n.saturating_sub(1);
                    }
                }
                _ => {
                    if self.files.get(e.path()).is_some_and(|o| o == cpv) {
                        self.files.remove(e.path());
                    }
                }
            }
        }
    }

    pub fn owner(&self, path: &str) -> Option<&str> {
        self.files.get(path).map(String::as_str)
    }
}

/// CONFIG_PROTECT="/etc", CONFIG_PROTECT_MASK="/etc/env.d" (profile).
fn protected(path: &str) -> bool {
    path.starts_with("/etc/") && !path.starts_with("/etc/env.d/")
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
            let m = fs::symlink_metadata(from)?;
            if m.file_type().is_symlink() {
                std::os::unix::fs::symlink(fs::read_link(from)?, &tmp)?;
            } else {
                fs::copy(from, &tmp)?;
            }
            fs::rename(&tmp, to)
        }
        Err(e) => Err(e),
    }
}

fn cfg_name(target: &Path) -> PathBuf {
    let name = target.file_name().unwrap_or_default().to_string_lossy().into_owned();
    (0..10000)
        .map(|i| target.with_file_name(format!("._cfg{i:04}_{name}")))
        .find(|p| fs::symlink_metadata(p).is_err())
        .unwrap_or_else(|| target.with_file_name(format!("._cfg9999_{name}")))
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
    let old_cpv = old.map(|o| o.pkg.cpv.as_str());
    let cat_dir = root.join(vdb::VDB).join(text("CATEGORY"));
    let dest = cat_dir.join(&pf);
    let preinst = text("DEFINED_PHASES").split_whitespace().any(|p| p == "preinst");
    let mut early = false; // vdb entry made only so Portage finds the ebuild for preinst
    let result = (|| {
        if !unpacked {
            unpack(root, pkg, &cpv)?;
        }
        if preinst {
            // Portage runs an ebuild only from a repository or the vdb.
            if !dest.exists() {
                fs::create_dir_all(&dest)?;
                early = true;
                for (k, v) in &meta {
                    fs::write(dest.join(k), v)?;
                }
            }
            scripts.preinst(root, &dest, &stage.join("image"), &stage.join("portage-tmp"), &mut notes);
        }
        if let Some(o) = old {
            scripts.run(root, &o.dir, "prerm", &mut notes);
        }
        merge_staged(root, &stage, &cpv, old_cpv, &old_contents, owners, &mut notes)
    })();
    let _ = fs::remove_dir_all(&stage);
    if result.is_err() && early {
        let _ = fs::remove_dir_all(&dest);
    }
    let contents = result?;

    // The vdb entry, complete, written last: Portage sees the package only now.
    fs::create_dir_all(&cat_dir)?;
    let tmp = cat_dir.join(format!("-yoi-new-{pf}"));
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
    if let Some(o) = old
        && o.dir.exists() {
            scripts.run(root, &o.dir, "postrm", &mut notes);
            fs::remove_dir_all(&o.dir)?;
        }
    if dest.exists() {
        fs::remove_dir_all(&dest)?;
    }
    fs::rename(&tmp, &dest)?;
    if let Some(o) = old {
        owners.forget(&o.pkg.cpv, &old_contents);
    }
    owners.add(&cpv, &contents);

    scripts.run(root, &dest, "postinst", &mut notes);
    Ok(notes)
}

#[allow(clippy::too_many_arguments)]
fn merge_staged(
    root: &Path,
    stage: &Path,
    cpv: &str,
    old_cpv: Option<&str>,
    old_entries: &[Entry],
    owners: &Owners,
    notes: &mut Notes,
) -> io::Result<Vec<Entry>> {
    let image = stage.join("image");
    let mut tree = Vec::new();
    if image.exists() {
        walk(&image, "", &mut tree)?;
    }
    let old_md5: HashMap<&str, &str> = old_entries
        .iter()
        .filter_map(|e| match e {
            Entry::Obj { path, md5, .. } => Some((path.as_str(), md5.as_str())),
            _ => None,
        })
        .collect();
    let old_paths: HashSet<&str> = old_entries.iter().map(Entry::path).collect();

    // 1. Collisions, before anything is touched.
    let mut collisions = Vec::new();
    for (rel, m) in &tree {
        let target = under(root, rel);
        let Ok(have) = fs::symlink_metadata(&target) else { continue };
        if m.is_dir() {
            if !have.is_dir() && !fs::metadata(&target).is_ok_and(|t| t.is_dir()) {
                collisions.push(format!("{rel}: a file is in the way of a directory"));
            }
            continue;
        }
        if have.is_dir() {
            collisions.push(format!("{rel}: a directory is in the way of a file"));
            continue;
        }
        if old_paths.contains(rel.as_str()) {
            continue;
        }
        match owners.owner(rel) {
            Some(o) if o != cpv => collisions.push(format!("{rel}: belongs to {o}")),
            Some(_) => {}
            None if protected(rel) => {}
            None => notes.push(format!("{cpv}: replaced the unowned file {rel}")),
        }
    }
    if !collisions.is_empty() {
        let n = collisions.len();
        collisions.truncate(10);
        return Err(err(format!(
            "{cpv}: {n} file collision(s), nothing installed:\n  {}",
            collisions.join("\n  ")
        )));
    }

    // 2. Merge.
    let mut contents = Vec::new();
    for (rel, m) in &tree {
        let from = image.join(rel.trim_start_matches('/'));
        let target = under(root, rel);
        let mtime = m.mtime().to_string();
        if m.is_dir() {
            if fs::symlink_metadata(&target).is_err() {
                fs::create_dir(&target)?;
                fs::set_permissions(&target, m.permissions())?;
                if gpkg::is_root() {
                    lchown(&target, Some(m.uid()), Some(m.gid()))?;
                }
            }
            contents.push(Entry::Dir(rel.clone()));
        } else if m.file_type().is_symlink() {
            let link = fs::read_link(&from)?.to_string_lossy().into_owned();
            place(&from, &target)?;
            contents.push(Entry::Sym { path: rel.clone(), target: link, mtime });
        } else {
            let md5 = md5_file(&from)?;
            let mut dest = target.clone();
            if protected(rel) && target.is_file() {
                let current = md5_file(&target)?;
                let pristine = old_md5.get(rel.as_str()) == Some(&current.as_str());
                if !pristine && current != md5 {
                    dest = cfg_name(&target);
                    notes.push(format!(
                        "{rel}: you changed it; the new version is {}",
                        dest.display()
                    ));
                }
            }
            place(&from, &dest)?;
            contents.push(Entry::Obj { path: rel.clone(), md5, mtime });
        }
    }

    // 3. Files of the replaced version that the new one no longer has.
    if let Some(old_cpv) = old_cpv {
        let new_paths: HashSet<&str> = contents.iter().map(Entry::path).collect();
        let stale: Vec<Entry> = old_entries
            .iter()
            .filter(|e| !new_paths.contains(e.path()))
            .cloned()
            .collect();
        unmerge(root, old_cpv, &stale, owners, notes)?;
    }
    Ok(contents)
}

/// Removes the files of `entries` that still belong to `cpv`.
fn unmerge(
    root: &Path,
    cpv: &str,
    entries: &[Entry],
    owners: &Owners,
    notes: &mut Notes,
) -> io::Result<()> {
    let mut sorted: Vec<&Entry> = entries.iter().collect();
    // Deepest paths first, so directories are empty when we reach them.
    sorted.sort_by(|a, b| b.path().cmp(a.path()));
    for e in sorted {
        let target = under(root, e.path());
        match e {
            Entry::Obj { path, md5, .. } => {
                if owners.owner(path).is_some_and(|o| o != cpv) {
                    continue;
                }
                if !target.is_file() {
                    continue;
                }
                if protected(path) && md5_file(&target)? != *md5 {
                    notes.push(format!("{path}: changed since install, kept"));
                    continue;
                }
                remove_if_present(&target)?;
            }
            Entry::Sym { path, .. } => {
                if owners.owner(path).is_some_and(|o| o != cpv) {
                    continue;
                }
                if fs::symlink_metadata(&target).is_ok_and(|m| m.file_type().is_symlink()) {
                    remove_if_present(&target)?;
                }
            }
            Entry::Dir(path) => {
                if owners.dirs.get(path).copied().unwrap_or(0) > 1 {
                    continue;
                }
                // Fails when not empty: other files live there.
                let _ = fs::remove_dir(&target);
            }
        }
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
    owners.forget(&inst.pkg.cpv, &entries);
    scripts.run(root, &inst.dir, "postrm", &mut notes);
    fs::remove_dir_all(&inst.dir)?;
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
            let mut owners = Owners::load(&self.installed()).unwrap();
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
        let mut owners = Owners::load(&env.installed()).unwrap();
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
    fn shared_directories_stay() {
        let env = Env::new("shared");
        let a = env.pkg("app-misc/a-1", &[("usr", D, 0), ("usr/share", D, 0), ("usr/share/a", Some("a"), 0o644)]);
        let b = env.pkg("app-misc/b-1", &[("usr", D, 0), ("usr/share", D, 0), ("usr/share/b", Some("b"), 0o644)]);
        env.install(&a, "app-misc/a-1", None).unwrap();
        env.install(&b, "app-misc/b-1", None).unwrap();
        let mut owners = Owners::load(&env.installed()).unwrap();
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
            let mut owners = Owners::load(&env.installed()).unwrap();
            let mut entry = crate::index::Pkg::default();
            entry.set("CPV", cpv);
            install(&env.root, p, &entry, old, &mut owners, &scripts, false).unwrap()
        };
        let root = format!("{}/", env.root.display());

        let notes = run(&pkg("app-misc", "foo-1", "postinst prerm postrm\n", true), "app-misc/foo-1", None);
        assert!(notes.is_empty(), "{notes:?}");
        let old = env.find("app-misc/foo-1");
        let notes = run(&pkg("app-misc", "foo-2", "preinst postinst prerm\n", true), "app-misc/foo-2", Some(&old));
        let mut owners = Owners::load(&env.installed()).unwrap();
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
