// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! What the user asked for, as opposed to what came along as a dependency:
//! `world` (one atom per line), `world_sets`, and the base system in the
//! profile. Also the packages the user holds at their version.

use crate::atom::Atom;
use crate::moves;
use crate::sets;
use crate::version::Cpv;
use std::collections::{BTreeMap, BTreeSet};
use std::fs;
use std::io::{self, Write};
use std::path::{Path, PathBuf};

pub const WORLD: &str = "var/lib/yoi/world";
pub const WORLD_SETS: &str = "var/lib/yoi/world_sets";
/// The members of the user's sets that were offered or installed (C114).
pub const OFFERED: &str = "var/lib/yoi/set-members";
pub const HOLD: &str = "etc/yoi/hold";
const SYSTEM: [&str; 2] = [
    "usr/share/yoicore/repo/profiles/yoicore/amd64/packages",
    "etc/yoi/profile/packages",
];

/// Our directories, and where the same files were until C140.
pub const PLACES: [(&str, &str); 2] = [("etc/yoi", "etc/portage"), ("var/lib/yoi", "var/lib/portage")];

/// Where `file` is: still in the old place on a system that no `yoi update`
/// has tidied since.
pub fn place(root: &Path, file: &str) -> PathBuf {
    let new = root.join(file);
    let old = PLACES.iter().find_map(|(new, old)| Some(root.join(old).join(file.strip_prefix(new)?.strip_prefix('/')?)));
    old.filter(|old| !new.exists() && old.exists()).unwrap_or(new)
}

/// The lines of a list file, without comments; empty when it is missing.
pub fn lines(root: &Path, file: &str) -> io::Result<BTreeSet<String>> {
    let path = place(root, file);
    match fs::read_to_string(&path) {
        Ok(t) => Ok(t
            .lines()
            .map(|l| l.split('#').next().unwrap_or("").trim().to_string())
            .filter(|l| !l.is_empty())
            .collect()),
        Err(e) if e.kind() == io::ErrorKind::NotFound => Ok(BTreeSet::new()),
        Err(e) => Err(io::Error::new(e.kind(), format!("{}: {e}", path.display()))),
    }
}

/// Adds and drops lines, through a temporary file; the rest stays as it is.
pub fn edit(root: &Path, file: &str, add: &[String], drop: &dyn Fn(&str) -> bool) -> io::Result<()> {
    let have = lines(root, file)?;
    let add: Vec<&String> = add.iter().filter(|a| !have.contains(*a)).collect();
    if add.is_empty() && !have.iter().any(|l| drop(l)) {
        return Ok(());
    }
    let old = fs::read_to_string(place(root, file)).unwrap_or_default();
    let text: String = old
        .lines()
        .filter(|l| {
            let l = l.split('#').next().unwrap_or("").trim();
            l.is_empty() || !drop(l)
        })
        .chain(add.into_iter().map(String::as_str))
        .map(|l| format!("{l}\n"))
        .collect();
    let path = root.join(file);
    if let Some(d) = path.parent() {
        fs::create_dir_all(d)?;
    }
    let tmp = path.with_extension("yoi-new");
    fs::write(&tmp, text)?;
    // Else a power cut can leave the name with nothing in it.
    fs::File::open(&tmp)?.sync_all()?;
    if let Ok(m) = fs::metadata(&path) {
        use std::os::unix::fs::MetadataExt;
        fs::set_permissions(&tmp, m.permissions())?;
        let _ = std::os::unix::fs::chown(&tmp, Some(m.uid()), Some(m.gid()));
    }
    fs::rename(tmp, path)
}

const UNFINISHED: &str = "var/lib/yoi/unfinished";

/// There while packages change (C112): after a power cut their files can be
/// empty, and their last scripts did not run.
#[derive(Default, Debug, PartialEq)]
pub struct Unfinished {
    /// The version of the system from before.
    pub version: Option<u32>,
    /// yoi turned `flushoncommit` on, not the user.
    pub flush: bool,
    /// `category/name-version` and slot: a damaged entry no longer knows it.
    pub packages: BTreeMap<String, String>,
}

impl Unfinished {
    pub fn read(root: &Path) -> io::Result<Option<Unfinished>> {
        if !root.join(UNFINISHED).exists() {
            return Ok(None);
        }
        let lines = lines(root, UNFINISHED)?;
        Ok(Some(Unfinished {
            version: lines.iter().find_map(|l| l.strip_prefix("version ")?.parse().ok()),
            flush: lines.contains("flush"),
            packages: lines.iter().filter_map(|l| l.split_once(':')).map(|(p, slot)| (p.into(), slot.into())).collect(),
        }))
    }

    /// On the disk when it returns; with nothing in it, the file goes.
    pub fn write(&self, root: &Path) -> io::Result<()> {
        let path = root.join(UNFINISHED);
        let dir = path.parent().unwrap();
        if *self == Unfinished::default() {
            return match fs::remove_file(&path) {
                Err(e) if e.kind() == io::ErrorKind::NotFound => Ok(()),
                r => r.and_then(|()| fs::File::open(dir)?.sync_all()),
            };
        }
        let new_dir = !dir.exists();
        fs::create_dir_all(dir)?;
        let mut text = self.version.map_or(String::new(), |v| format!("version {v}\n"));
        text += if self.flush { "flush\n" } else { "" };
        self.packages.iter().for_each(|(p, slot)| text += &format!("{p}:{slot}\n"));
        let tmp = path.with_extension("yoi-new");
        let mut f = fs::File::create(&tmp)?;
        f.write_all(text.as_bytes())?;
        f.sync_all()?;
        fs::rename(tmp, &path)?;
        fs::File::open(dir)?.sync_all()?;
        if new_dir { fs::File::open(dir.parent().unwrap())?.sync_all() } else { Ok(()) }
    }
}

/// Packages the user says are there without yoi
/// (`package.provided`).
pub fn provided(root: &Path) -> io::Result<Vec<Cpv>> {
    let text = config_text(&place(root, "etc/yoi/profile/package.provided"))?;
    Ok(text.lines().filter_map(|l| Cpv::parse(l.split('#').next()?.trim())).collect())
}

/// A file of settings, or all the files of the directory of that name;
/// empty when it is missing.
pub fn config_text(path: &Path) -> io::Result<String> {
    if !path.is_dir() {
        return match fs::read_to_string(path) {
            Err(e) if e.kind() == io::ErrorKind::NotFound => Ok(String::new()),
            r => r.map_err(|e| io::Error::new(e.kind(), format!("{}: {e}", path.display()))),
        };
    }
    let mut files = fs::read_dir(path)?.map(|e| e.map(|e| e.path())).collect::<io::Result<Vec<_>>>()?;
    files.retain(|p| !p.file_name().is_some_and(|n| n.to_string_lossy().starts_with('.') || n.to_string_lossy().ends_with('~')));
    files.sort();
    files.iter().map(|p| Ok(config_text(p)? + "\n")).collect()
}

/// The packages of the base system.
pub fn system(root: &Path) -> io::Result<Vec<Atom>> {
    let mut out = Vec::new();
    for f in SYSTEM {
        out.extend(lines(root, f)?.iter().filter_map(|l| Atom::parse(l.strip_prefix('*')?).ok()));
    }
    Ok(out)
}

/// Everything that must stay with what it needs: the base system, the
/// packages the user installed, and the sets of `sets` (`@name`). An error when that cannot be
/// told: a guess could remove the system.
pub fn roots(root: &Path, sets: BTreeSet<String>) -> Result<Vec<Atom>, String> {
    let mut out = system(root).map_err(|e| e.to_string())?;
    if out.is_empty() {
        return Err(format!(
            "cannot tell what is needed: no list of the base system ({})",
            root.join(SYSTEM[0]).display()
        ));
    }
    let mut words: Vec<String> = sets.into_iter().collect();
    words.extend(lines(root, WORLD).map_err(|e| e.to_string())?);
    for w in sets::expand(root, &words)? {
        out.push(Atom::parse(&w)?);
    }
    // By its old names and by the new ones: a set of the user can have either.
    let moves = moves::read(root).map_err(|e| e.to_string())?;
    let new = out.iter().flat_map(|a| moves::later(&a.to_string(), &moves)).map(|w| Atom::parse(&w));
    let new = new.collect::<Result<Vec<Atom>, String>>()?;
    out.extend(new);
    Ok(out)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn what_an_update_left_unfinished() {
        let root = std::env::temp_dir().join(format!("yoi2-unfinished-{}", std::process::id()));
        fs::create_dir_all(&root).unwrap();
        assert_eq!(Unfinished::read(&root).unwrap(), None);
        Unfinished::default().write(&root).unwrap();
        let some = Unfinished { version: Some(7), flush: true, packages: [("sys-kernel/k-6.1-r2".into(), "6.1".into())].into() };
        some.write(&root).unwrap();
        assert_eq!(Unfinished::read(&root).unwrap(), Some(some));
        // Cut while it was written on a file system that lost the text.
        fs::write(root.join(UNFINISHED), "").unwrap();
        assert_eq!(Unfinished::read(&root).unwrap(), Some(Unfinished::default()));
        Unfinished::default().write(&root).unwrap();
        assert_eq!(Unfinished::read(&root).unwrap(), None);
        fs::remove_dir_all(root).unwrap();
    }

    #[test]
    fn world_edits_keep_the_rest() {
        let root = std::env::temp_dir().join(format!("yoi2-world-{}", std::process::id()));
        fs::create_dir_all(root.join("var/lib/portage")).unwrap();
        // In the old place: the first change moves it.
        fs::write(root.join("var/lib/portage/world"), "app-misc/b\n# mine\nsys-apps/a:0\n").unwrap();
        edit(&root, WORLD, &["app-misc/c".into(), "sys-apps/a:0".into()], &|l| l == "app-misc/b").unwrap();
        assert_eq!(fs::read_to_string(root.join(WORLD)).unwrap(), "# mine\nsys-apps/a:0\napp-misc/c\n");
        // Without the list of the base system nothing may be called unneeded.
        assert!(roots(&root, BTreeSet::new()).unwrap_err().contains("cannot tell"));
        fs::remove_dir_all(root).unwrap();
    }
}
