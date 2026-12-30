// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! Old kernels (C114). Each version is a slot of its own, so none replaces
//! another, and no package owns the files that installkernel copies to /boot.

use crate::index::cp_of;
use crate::scripts::command;
use crate::vdb::Installed;
use crate::world::Unfinished;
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
/// older ones. All stay when none of them is in use (a chroot from the ISO):
/// which one works is not known.
pub fn sort(root: &Path, inst: &[Installed]) -> (Vec<usize>, Vec<usize>) {
    let mut kernels: Vec<(usize, String)> = (0..inst.len()).filter_map(|i| Some((i, version(&inst[i])?))).collect();
    kernels.sort_by(|a, b| inst[b.0].pkg.cpv().version.cmp(&inst[a.0].pkg.cpv().version));
    let running = running(root);
    let known = kernels.iter().any(|k| running.as_ref() == Some(&k.1));
    // Their files in /boot may be damaged.
    let unfinished = Unfinished::read(root).ok().flatten().unwrap_or_default().packages;
    let names: Vec<String> =
        fs::read_dir(root.join("boot")).into_iter().flatten().flatten().filter_map(|e| e.file_name().into_string().ok()).collect();
    let there = |kind: &str, v: &str| {
        names.iter().any(|n| !n.ends_with(".old") && boot_file(n).is_some_and(|f| (f.0, f.1) == (kind, v)))
    };
    let (mut keep, mut old, mut whole) = (Vec::new(), Vec::new(), 0);
    for (i, v) in kernels {
        let newest = whole < KEEP;
        let starts = newest && !unfinished.contains_key(&inst[i].pkg.cpv) && there("vmlinuz", &v) && there("initramfs", &v);
        whole += starts as usize;
        if starts || !known || running.as_ref() == Some(&v) {
            keep.push(i);
        } else if !newest {
            old.push(i);
        }
    }
    (keep, old)
}

/// Whether GRUB's menu names a file of our kernels that is gone: also what a
/// run that was cut, or a grub-mkconfig that failed, left behind.
fn names_missing(menu: &str, boot: &Path) -> bool {
    let files = menu.split_whitespace().filter(|w| w.starts_with('/')).filter_map(|w| w.rsplit('/').next());
    files.filter(|f| boot_file(f).is_some()).any(|f| !boot.join(f).exists())
}

/// Deletes from /boot the files of our kernels that are not installed any more
/// (`inst`: those that are), then makes GRUB's menu anew if it still names some. How many kernels.
pub fn clean_boot<'a>(root: &Path, inst: impl Iterator<Item = &'a Installed>) -> io::Result<usize> {
    let Some(running) = running(root) else { return Ok(0) };
    let stay: HashSet<String> = inst.filter_map(version).chain([running]).collect();
    let boot = root.join("boot");
    let (mut gone, mut failed) = (HashSet::new(), None);
    for e in fs::read_dir(&boot).into_iter().flatten().flatten() {
        let name = e.file_name().into_string().unwrap_or_default();
        let Some((_, version, release)) = boot_file(&name) else { continue };
        // With its modules there, somebody else installed it.
        if !stay.contains(version) && !root.join("lib/modules").join(release).join("kernel").exists() {
            match fs::remove_file(e.path()) {
                Ok(()) => _ = gone.insert(release.to_string()),
                Err(e) => _ = failed.get_or_insert(e), // the menu first
            }
        }
    }
    let (program, menu) = (Path::new("/usr/bin/grub-mkconfig"), boot.join("grub/grub.cfg"));
    let program = if program.exists() { program } else { Path::new("/usr/sbin/grub-mkconfig") };
    // It writes the menu of the system that runs it.
    let mut made = Ok(());
    if root == Path::new("/") && fs::read_to_string(&menu).is_ok_and(|m| names_missing(&m, &boot)) {
        let out = command(program, root).arg("-o").arg(menu).output()?;
        if !out.status.success() {
            made = Err(io::Error::other(format!("grub-mkconfig: {}", String::from_utf8_lossy(&out.stderr).trim())));
        }
    }
    failed.map_or(made, Err).map(|()| gone.len())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_menu_with_a_kernel_that_is_gone() {
        let boot = std::env::temp_dir().join(format!("yoi2-menu-{}", std::process::id()));
        fs::create_dir_all(&boot).unwrap();
        for f in ["vmlinuz-6.18.72-dist", "initramfs-6.18.72-dist.img"] {
            fs::write(boot.join(f), "").unwrap();
        }
        let menu = |v: &str| format!("\tlinux\t/vmlinuz-{v}-dist root=UUID=r ro\n\tinitrd\t/amd-uc.img /initramfs-{v}-dist.img\n");
        assert!(!names_missing(&(menu("6.18.72") + "linux /boot/vmlinuz-6.1.0-other\n"), &boot));
        assert!(names_missing(&(menu("6.18.73") + &menu("6.18.72")), &boot));
        fs::remove_file(boot.join("initramfs-6.18.72-dist.img")).unwrap();
        assert!(names_missing(&menu("6.18.72").replace(" /", " /@/boot/"), &boot));
        fs::remove_dir_all(boot).unwrap();
    }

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
