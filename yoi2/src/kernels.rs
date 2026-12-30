// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! Old kernels (C114). Each version is a slot of its own, so none replaces
//! another, and no package owns the files that installkernel copies to /boot.

use crate::index::cp_of;
use crate::scripts::command;
use crate::vdb::Installed;
use std::collections::HashSet;
use std::fs;
use std::io;
use std::path::Path;

pub const KERNEL: &str = "sys-kernel/vanilla-kernel";
/// That can start, besides the one in use.
const KEEP: usize = 2;

/// `6.18.71`, as in the names of its files; None: another package.
fn version(p: &Installed) -> Option<String> {
    let v = p.pkg.cpv().version.without_revision();
    (cp_of(&p.pkg.cpv) == KERNEL).then(|| if v.matches('.').count() == 1 { format!("{v}.0") } else { v.into() })
}

/// The version of the kernel in use, of whatever make.
fn running(root: &Path) -> Option<String> {
    let release = fs::read_to_string(root.join("proc/sys/kernel/osrelease")).ok()?;
    Some(release.trim().split('-').next()?.to_string())
}

/// `initramfs-6.18.71-dist.img.old`: its kind, version and release. None: not
/// a file of our kernels.
fn boot_file(name: &str) -> Option<(&str, &str, &str)> {
    let (kind, rest) = name.split_once('-')?;
    let release = ["", ".old", ".img", ".img.old"].iter().find_map(|end| {
        rest.strip_suffix(end).filter(|r| r.ends_with("-dist") || r.ends_with("-dist-hardened"))
    })?;
    let version = release.split_once('-')?.0;
    let ours = ["vmlinuz", "System.map", "config", "initramfs"].contains(&kind)
        && release[version.len()..].starts_with("-dist")
        && version.bytes().all(|b| b.is_ascii_digit() || b == b'.');
    ours.then_some((kind, version, release))
}

/// The installed kernels to keep: the one in use, the way back when a new one
/// does not start, and the newest two that have their files in /boot. And the
/// older ones, if it is known which one is in use.
pub fn sort(root: &Path, inst: &[Installed]) -> (Vec<usize>, Vec<usize>) {
    let mut kernels: Vec<(usize, String)> = (0..inst.len()).filter_map(|i| Some((i, version(&inst[i])?))).collect();
    kernels.sort_by(|a, b| inst[b.0].pkg.cpv().version.cmp(&inst[a.0].pkg.cpv().version));
    let running = running(root);
    let names: Vec<String> =
        fs::read_dir(root.join("boot")).into_iter().flatten().flatten().filter_map(|e| e.file_name().into_string().ok()).collect();
    let there = |kind: &str, v: &str| {
        names.iter().any(|n| !n.ends_with(".old") && boot_file(n).is_some_and(|f| (f.0, f.1) == (kind, v)))
    };
    let (mut keep, mut old, mut whole) = (Vec::new(), Vec::new(), 0);
    for (i, v) in kernels {
        let newest = whole < KEEP;
        let starts = newest && there("vmlinuz", &v) && there("initramfs", &v);
        whole += starts as usize;
        if starts || running.as_ref() == Some(&v) {
            keep.push(i);
        } else if !newest && running.is_some() {
            old.push(i);
        }
    }
    (keep, old)
}

/// Deletes from /boot the files of our kernels that are not installed any more
/// (`inst`: those that are), then makes GRUB's menu anew. How many kernels.
pub fn clean_boot<'a>(root: &Path, inst: impl Iterator<Item = &'a Installed>) -> io::Result<usize> {
    let Some(running) = running(root) else { return Ok(0) };
    let stay: HashSet<String> = inst.filter_map(version).chain([running]).collect();
    let mut gone = HashSet::new();
    for e in fs::read_dir(root.join("boot")).into_iter().flatten().flatten() {
        let name = e.file_name().into_string().unwrap_or_default();
        let Some((_, version, release)) = boot_file(&name) else { continue };
        // With its modules there, somebody else installed it.
        if !stay.contains(version) && !root.join("lib/modules").join(release).join("kernel").exists() {
            fs::remove_file(e.path())?;
            gone.insert(release.to_string());
        }
    }
    let (program, menu) = (Path::new("/usr/bin/grub-mkconfig"), Path::new("/boot/grub/grub.cfg"));
    let program = if program.exists() { program } else { Path::new("/usr/sbin/grub-mkconfig") };
    // It writes the menu of the system that runs it.
    if !gone.is_empty() && root == Path::new("/") && menu.exists() {
        let out = command(program, root).arg("-o").arg(menu).output()?;
        if !out.status.success() {
            return Err(io::Error::other(format!("grub-mkconfig: {}", String::from_utf8_lossy(&out.stderr).trim())));
        }
    }
    Ok(gone.len())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn files_of_our_kernels() {
        for (name, version) in [("vmlinuz-6.18.71-dist", "6.18.71"), ("vmlinuz-6.18.71-dist.old", "6.18.71"),
            ("initramfs-6.19.0-dist-hardened.img.old", "6.19.0"), ("System.map-6.18.71-dist", "6.18.71")] {
            assert_eq!(boot_file(name).map(|f| f.1), Some(version), "{name}");
        }
        for name in ["vmlinuz-6.18.71", "vmlinuz-6.18.71-zen1-dist", "vmlinuz-6.18.71-dist-mine", "amd-uc.img", "grub", "yoi",
            "vmlinuz-mine-dist", "backup-6.18.71-dist", "initramfs-6.18.71-dist.img.bak", "vmlinuz-dist"] {
            assert_eq!(boot_file(name), None, "{name}");
        }
    }
}
