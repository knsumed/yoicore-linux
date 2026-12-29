// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! What the user asked for, as opposed to what came along as a dependency.
//! Portage's own files, so `emerge --depclean` and yoi agree: `world` (one
//! atom per line), `world_sets`, and @system in the profile. Also the
//! packages the user holds at their version.

use crate::atom::Atom;
use crate::sets;
use crate::version::Cpv;
use std::collections::BTreeSet;
use std::fs;
use std::io;
use std::path::Path;

pub const WORLD: &str = "var/lib/portage/world";
pub const WORLD_SETS: &str = "var/lib/portage/world_sets";
pub const HOLD: &str = "etc/yoi/hold";
const SYSTEM: [&str; 2] = [
    "usr/share/yoicore/repo/profiles/yoicore/amd64/packages",
    "etc/portage/profile/packages",
];

/// The lines of a list file, without comments; empty when it is missing.
pub fn lines(root: &Path, file: &str) -> io::Result<BTreeSet<String>> {
    match fs::read_to_string(root.join(file)) {
        Ok(t) => Ok(t
            .lines()
            .map(|l| l.split('#').next().unwrap_or("").trim().to_string())
            .filter(|l| !l.is_empty())
            .collect()),
        Err(e) if e.kind() == io::ErrorKind::NotFound => Ok(BTreeSet::new()),
        Err(e) => Err(io::Error::new(e.kind(), format!("{}: {e}", root.join(file).display()))),
    }
}

/// Adds and drops lines, through a temporary file; the rest stays as it is.
pub fn edit(root: &Path, file: &str, add: &[String], drop: &dyn Fn(&str) -> bool) -> io::Result<()> {
    let have = lines(root, file)?;
    let add: Vec<&String> = add.iter().filter(|a| !have.contains(*a)).collect();
    if add.is_empty() && !have.iter().any(|l| drop(l)) {
        return Ok(());
    }
    let old = fs::read_to_string(root.join(file)).unwrap_or_default();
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
    if let Ok(m) = fs::metadata(&path) {
        // Portage's group must still be able to write it.
        use std::os::unix::fs::MetadataExt;
        fs::set_permissions(&tmp, m.permissions())?;
        let _ = std::os::unix::fs::chown(&tmp, Some(m.uid()), Some(m.gid()));
    }
    fs::rename(tmp, path)
}

/// Packages the user says are there without Portage or yoi
/// (`package.provided`).
pub fn provided(root: &Path) -> io::Result<Vec<Cpv>> {
    let text = config_text(&root.join("etc/portage/profile/package.provided"))?;
    Ok(text.lines().filter_map(|l| Cpv::parse(l.split('#').next()?.trim())).collect())
}

/// A file of /etc/portage, or all the files of the directory of that name;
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
    Ok(out)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn world_edits_keep_the_rest() {
        let root = std::env::temp_dir().join(format!("yoi2-world-{}", std::process::id()));
        fs::create_dir_all(root.join("var/lib/portage")).unwrap();
        fs::write(root.join(WORLD), "app-misc/b\n# mine\nsys-apps/a:0\n").unwrap();
        edit(&root, WORLD, &["app-misc/c".into(), "sys-apps/a:0".into()], &|l| l == "app-misc/b").unwrap();
        assert_eq!(fs::read_to_string(root.join(WORLD)).unwrap(), "# mine\nsys-apps/a:0\napp-misc/c\n");
        // Without the list of the base system nothing may be called unneeded.
        assert!(roots(&root, BTreeSet::new()).unwrap_err().contains("cannot tell"));
        fs::remove_dir_all(root).unwrap();
    }
}
