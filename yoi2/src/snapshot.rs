// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! Earlier versions of the system (C99): `yoi update` keeps the system as it
//! was, GRUB can start it, `yoi rollback` goes back to it.
//!
//! The installer makes these Btrfs subvolumes: `@` (the system), `@home`,
//! `@log`, `@flatpak` and `@snapshots`; /boot is a file system of its own.
//! Version N is the subvolume `@snapshots/N`, writable so that it can start,
//! and /boot/yoi/N: its kernel, its initramfs, its grub.cfg and `info`.

use std::fs;
use std::io::{self, Read};
use std::os::unix::fs::DirBuilderExt;
use std::path::{Path, PathBuf};
use std::process::Command;

const KEEP: usize = 5;
const TOP: &str = "/run/yoi/btrfs";
/// There from `yoi rollback` until the restart, which empties /run.
const GOING_BACK: &str = "/run/yoi/going-back";
/// Left free on /boot for the kernel of the update, and on the disk.
const BOOT_FREE: u64 = 200 << 20;
const DISK_FREE: u64 = 3 << 30;

/// What `/` is: its subvolume and its device; None: not made by our installer.
pub fn running() -> Option<(String, String)> {
    root_of(&fs::read_to_string("/proc/self/mountinfo").ok()?)
}

fn root_of(mountinfo: &str) -> Option<(String, String)> {
    let mounts = || mountinfo.lines().map(|l| l.split(' ').collect::<Vec<_>>()).filter(|f| f.len() > 6);
    mounts().find(|f| f[4] == "/boot")?;
    let f = mounts().rfind(|f| f[4] == "/")?;
    let dash = f.iter().position(|w| *w == "-")?;
    let ours = f[3] == "/@" || f[3].starts_with("/@snapshots/");
    (ours && f.get(dash + 1) == Some(&"btrfs")).then(|| (f[3].to_string(), f[dash + 2].to_string()))
}

/// The number of the earlier version that runs now, if one does.
pub fn earlier() -> Option<u32> {
    running()?.0.strip_prefix("/@snapshots/")?.parse().ok()
}

/// Whether `yoi rollback` waits for the restart: the system that runs has
/// become a version, as if it had been started from the menu.
pub fn going_back() -> bool {
    Path::new(GOING_BACK).exists()
}

fn cmd(program: &str, args: &[&str]) -> Result<String, String> {
    let out = Command::new(program).args(args).output().map_err(|e| format!("{program}: {e}"))?;
    if !out.status.success() {
        return Err(format!("{program} {}: {}", args.join(" "), String::from_utf8_lossy(&out.stderr).trim()));
    }
    Ok(String::from_utf8_lossy(&out.stdout).trim().to_string())
}

fn text(p: &Path) -> impl Fn(io::Error) -> String + '_ {
    move |e| format!("{}: {e}", p.display())
}

fn same(a: &Path, b: &Path) -> bool {
    let open = |p| fs::File::open(p).map(io::BufReader::new);
    let (Ok(la), Ok(lb), Ok(a), Ok(b)) = (fs::metadata(a), fs::metadata(b), open(a), open(b)) else {
        return false;
    };
    la.len() == lb.len() && a.bytes().zip(b.bytes()).all(|(x, y)| matches!((x, y), (Ok(x), Ok(y)) if x == y))
}

/// Never half a file under its name.
fn copy(from: &Path, to: &Path) -> Result<(), String> {
    let part = to.with_extension("yoi-part");
    fs::copy(from, &part).map_err(text(from))?;
    fs::File::open(&part).and_then(|f| f.sync_all()).map_err(text(&part))?;
    fs::rename(&part, to).map_err(text(to))
}

/// The files directly in a directory.
fn files(dir: &Path) -> Result<Vec<PathBuf>, String> {
    let entries = fs::read_dir(dir).and_then(|d| d.collect::<io::Result<Vec<_>>>()).map_err(text(dir))?;
    Ok(entries.into_iter().map(|e| e.path()).filter(|p| p.is_file() && !p.is_symlink()).collect())
}

/// GRUB's entry for version `id`, made from the first one of its own grub.cfg.
fn entry(grub_cfg: &str, id: u32, title: &str) -> Option<String> {
    let mut lines = grub_cfg.lines().skip_while(|l| !l.starts_with("menuentry "));
    lines.next()?;
    let mut out = format!("menuentry '{}' {{\n", title.replace('\'', ""));
    let mut subvolume = false;
    for l in lines.take_while(|l| *l != "}") {
        let words: Vec<&str> = l.split_whitespace().collect();
        if !matches!(words.first(), Some(&"linux" | &"initrd")) {
            out += &format!("{l}\n");
            continue;
        }
        let words = words.iter().map(|w| match *w {
            "rootflags=subvol=@" => {
                subvolume = true;
                format!("rootflags=subvol=@snapshots/{id}")
            }
            w if w.starts_with('/') => format!("/yoi/{id}{w}"),
            w => w.to_string(),
        });
        out += &format!("\t{}\n", words.collect::<Vec<_>>().join(" "));
    }
    subvolume.then_some(out + "}\n")
}

pub struct Store {
    top: PathBuf,
    boot: PathBuf,
}

impl Drop for Store {
    fn drop(&mut self) {
        if self.top == Path::new(TOP) {
            let _ = cmd("umount", &[TOP]);
        }
    }
}

impl Store {
    pub fn open() -> Result<Store, String> {
        let (_, device) = running().ok_or(
            "this system keeps no earlier versions: that needs a disk set up as btrfs by yoi-installer 0.1.0-r11 or later",
        )?;
        // For root only: an old version has the old faults of its programs.
        fs::DirBuilder::new().recursive(true).mode(0o700).create(TOP).map_err(text(Path::new(TOP)))?;
        if cmd("mountpoint", &["-q", TOP]).is_err() {
            cmd("mount", &["-t", "btrfs", "-o", "subvolid=5", &device, TOP])?;
        }
        Ok(Store { top: TOP.into(), boot: "/boot".into() })
    }

    fn subvolume(&self, id: u32) -> PathBuf {
        self.top.join("@snapshots").join(id.to_string())
    }

    fn kept(&self, id: u32) -> PathBuf {
        self.boot.join("yoi").join(id.to_string())
    }

    /// Every number in use, whole or not, oldest first.
    fn numbers(&self) -> Vec<u32> {
        let dirs = [self.top.join("@snapshots"), self.boot.join("yoi")];
        let mut all: Vec<u32> = dirs
            .iter()
            .filter_map(|d| fs::read_dir(d).ok())
            .flat_map(|d| d.flatten())
            .filter_map(|e| e.file_name().to_str()?.parse().ok())
            .collect();
        all.sort_unstable();
        all.dedup();
        all
    }

    /// The versions one can go back to, oldest first, with their date and reason.
    pub fn list(&self) -> Vec<(u32, String)> {
        let whole = |id: u32| {
            let info = fs::read_to_string(self.kept(id).join("info")).ok()?;
            self.subvolume(id).is_dir().then(|| (id, info.trim().to_string()))
        };
        self.numbers().into_iter().filter_map(whole).collect()
    }

    fn next(&self) -> u32 {
        self.numbers().last().map_or(1, |n| n + 1)
    }

    /// `info` comes last: without it the version does not count.
    fn save_boot(&self, id: u32, reason: &str) -> Result<(), String> {
        let dir = self.kept(id);
        fs::create_dir_all(&dir).map_err(text(&dir))?;
        let mut from = files(&self.boot)?;
        from.push(self.boot.join("grub/grub.cfg"));
        let older: Vec<PathBuf> = self.numbers().into_iter().filter(|n| *n != id).map(|n| self.kept(n)).collect();
        for f in &from {
            let name = f.file_name().unwrap();
            // A link to the copy of another version, never to the file in use:
            // that one may be written again in place.
            match older.iter().rev().map(|d| d.join(name)).find(|c| same(c, f)) {
                Some(c) => fs::hard_link(&c, dir.join(name)).map_err(text(&c))?,
                None => copy(f, &dir.join(name))?,
            }
        }
        let info = dir.join("info");
        fs::write(&info, format!("{}  {reason}\n", cmd("date", &["+%Y-%m-%d %H:%M"])?)).map_err(text(&info))
    }

    fn restore_boot(&self, id: u32) -> Result<(), String> {
        let dir = self.kept(id);
        let kept: Vec<PathBuf> = files(&dir)?.into_iter().filter(|f| !f.ends_with("info")).collect();
        for f in &kept {
            let name = f.file_name().unwrap();
            let to = if name == "grub.cfg" { self.boot.join("grub/grub.cfg") } else { self.boot.join(name) };
            copy(f, &to)?;
        }
        // A kernel whose modules this version does not have.
        for f in files(&self.boot)? {
            if !dir.join(f.file_name().unwrap()).exists() {
                fs::remove_file(&f).map_err(text(&f))?;
            }
        }
        Ok(())
    }

    fn entry(&self, id: u32, info: &str) -> Option<String> {
        entry(&fs::read_to_string(self.kept(id).join("grub.cfg")).ok()?, id, &format!("{id}: {info}"))
    }

    /// GRUB reads custom.cfg at each start (/etc/grub.d/41_custom).
    fn write_menu(&self) -> Result<(), String> {
        let mut entries = String::new();
        for (id, info) in self.list().iter().rev() {
            // One that cannot be read must not take the others away.
            entries += &self.entry(*id, info).unwrap_or_default();
        }
        let part = self.boot.join("grub/custom.yoi-new");
        let menu = format!("# Written by yoi: the earlier versions of the system.\nsubmenu 'Earlier versions of the system' {{\n{entries}}}\n");
        fs::write(&part, if entries.is_empty() { String::new() } else { menu }).map_err(text(&part))?;
        copy(&part, &self.boot.join("grub/custom.cfg"))?;
        fs::remove_file(&part).map_err(text(&part))
    }

    fn delete(&self, id: u32) -> Result<(), String> {
        // `info` first: half a version must not be offered.
        let _ = fs::remove_file(self.kept(id).join("info"));
        self.write_menu()?;
        let (sub, kept) = (self.subvolume(id), self.kept(id));
        if sub.exists() {
            cmd("btrfs", &["subvolume", "delete", &sub.to_string_lossy()])?;
        }
        if kept.exists() {
            fs::remove_dir_all(&kept).map_err(text(&kept))?;
        }
        Ok(())
    }

    fn free(&self, p: &Path) -> Result<u64, String> {
        let out = cmd("df", &["--block-size=1", "--output=avail", &p.to_string_lossy()])?;
        out.lines().last().and_then(|l| l.trim().parse().ok()).ok_or_else(|| format!("df: {out}"))
    }

    /// Deletes what a cut left behind, then the oldest versions until `keep`
    /// remain and there is room.
    fn make_room(&self, keep: usize, spare: &[u32]) -> Result<(), String> {
        let whole: Vec<u32> = self.list().iter().map(|v| v.0).collect();
        for id in self.numbers().into_iter().filter(|n| !whole.contains(n)) {
            self.delete(id)?;
        }
        let need: u64 = files(&self.boot)?.iter().filter_map(|f| f.metadata().ok()).map(|m| m.len()).sum();
        let mut left = whole.len();
        for id in whole.into_iter().filter(|n| !spare.contains(n)) {
            let room = self.free(&self.boot)? > need + BOOT_FREE && self.free(&self.top)? > DISK_FREE;
            if left <= keep && room {
                return Ok(());
            }
            self.delete(id)?;
            // The space comes back later otherwise.
            cmd("btrfs", &["subvolume", "sync", &self.top.to_string_lossy()])?;
            left -= 1;
        }
        if self.free(&self.boot)? < need + BOOT_FREE || self.free(&self.top)? < DISK_FREE {
            return Err("the disk or /boot is nearly full".into());
        }
        Ok(())
    }

    /// Keeps the system as it is now.
    pub fn take(&self, reason: &str) -> Result<u32, String> {
        self.make_room(KEEP - 1, &[])?;
        let id = self.next();
        self.save_boot(id, reason)?;
        self.entry(id, "").ok_or("grub.cfg has no entry that can be copied")?;
        let from = self.top.join("@");
        cmd("btrfs", &["subvolume", "snapshot", &from.to_string_lossy(), &self.subvolume(id).to_string_lossy()])?;
        self.write_menu()?;
        Ok(id)
    }

    /// The next start uses version `id`; the system of now becomes a version
    /// too.  Cut at any moment, the menu still starts version `id`.
    pub fn go_back(&self, id: u32, running: Option<u32>) -> Result<u32, String> {
        let spare: Vec<u32> = running.into_iter().chain([id]).collect();
        self.make_room(KEEP, &spare)?;
        let (system, new) = (self.top.join("@"), self.top.join("@new"));
        if new.exists() {
            cmd("btrfs", &["subvolume", "delete", &new.to_string_lossy()])?;
        }
        cmd("btrfs", &["subvolume", "snapshot", &self.subvolume(id).to_string_lossy(), &new.to_string_lossy()])?;
        let now = self.next();
        self.save_boot(now, &format!("before going back to {id}"))?;
        fs::rename(&system, self.subvolume(now)).map_err(text(&system))?;
        fs::rename(&new, &system).map_err(text(&new))?;
        self.write_menu()?;
        self.restore_boot(id)?;
        cmd("sync", &[])?;
        // It is done, with or without this.
        let _ = fs::write(GOING_BACK, "");
        Ok(now)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const CFG: &str = "set default=0\nmenuentry 'yoiCore Linux' --class gnu $menuentry_id_option 'x' {\n\tload_video\n\tif [ x$feature_platform_search_hint = xy ]; then\n\t  search --no-floppy --fs-uuid --set=root abc\n\tfi\n\techo\t'Loading'\n\tlinux\t/vmlinuz-6.18.71-dist root=UUID=r ro rootflags=subvol=@  quiet\n\tinitrd\t/amd-uc.img /initramfs-6.18.71-dist.img\n}\nsubmenu 'Advanced' {\n";

    #[test]
    fn grub_entry() {
        let e = entry(CFG, 7, "7: before the user's update").unwrap();
        assert!(e.starts_with("menuentry '7: before the users update' {\n\tload_video\n"));
        assert!(e.contains("\tlinux /yoi/7/vmlinuz-6.18.71-dist root=UUID=r ro rootflags=subvol=@snapshots/7 quiet\n"));
        assert!(e.contains("\tinitrd /yoi/7/amd-uc.img /yoi/7/initramfs-6.18.71-dist.img\n}\n"));
        assert!(!e.contains("Advanced"));
        assert_eq!(entry(&CFG.replace("subvol=@", "subvol=x"), 7, ""), None);
    }

    #[test]
    fn which_system_runs() {
        let boot = "30 25 8:3 / /boot rw - ext4 /dev/vda3 rw\n";
        let root = |sub: &str| format!("25 1 0:22 {sub} / rw,noatime shared:1 - btrfs /dev/vda4 rw,subvol={sub}\n{boot}");
        assert_eq!(root_of(&root("/@")), Some(("/@".into(), "/dev/vda4".into())));
        assert_eq!(root_of(&root("/@snapshots/3")).unwrap().0, "/@snapshots/3");
        assert_eq!(root_of(&root("/")), None); // btrfs of an older installer
        assert_eq!(root_of(&root("/@").replace("btrfs", "ext4")), None);
        assert_eq!(root_of(&root("/@").replace("/boot", "/mnt")), None);
    }

    #[test]
    fn boot_files_come_back() {
        let dir = std::env::temp_dir().join(format!("yoi-snapshot-{}", std::process::id()));
        let _ = fs::remove_dir_all(&dir);
        let s = Store { top: dir.join("top"), boot: dir.join("boot") };
        fs::create_dir_all(s.boot.join("grub")).unwrap();
        let put = |f: &str, c: &str| fs::write(s.boot.join(f), c).unwrap();
        put("vmlinuz-1", "one");
        put("grub/grub.cfg", CFG);
        for id in [1, 2] {
            fs::create_dir_all(s.subvolume(id)).unwrap();
            s.save_boot(id, "before an update").unwrap();
        }
        use std::os::unix::fs::MetadataExt;
        let inode = |p: PathBuf| fs::metadata(p).unwrap().ino();
        assert_eq!(inode(s.kept(1).join("vmlinuz-1")), inode(s.kept(2).join("vmlinuz-1")));
        assert_ne!(inode(s.kept(1).join("vmlinuz-1")), inode(s.boot.join("vmlinuz-1")));
        // The update: the same file written in place, a new kernel, a new menu.
        put("vmlinuz-1", "changed");
        put("vmlinuz-2", "two");
        put("grub/grub.cfg", "new");
        fs::create_dir_all(s.kept(3)).unwrap(); // cut before `info`
        assert_eq!(s.list().iter().map(|v| v.0).collect::<Vec<_>>(), [1, 2]);
        assert_eq!(s.next(), 4);
        s.write_menu().unwrap();
        let menu = fs::read_to_string(s.boot.join("grub/custom.cfg")).unwrap();
        assert!(menu.find("menuentry '2: ").unwrap() < menu.find("menuentry '1: ").unwrap());
        fs::remove_file(s.kept(1).join("grub.cfg")).unwrap(); // linked to the one of version 2
        fs::write(s.kept(1).join("grub.cfg"), "broken").unwrap();
        s.write_menu().unwrap();
        assert_eq!(fs::read_to_string(s.boot.join("grub/custom.cfg")).unwrap().matches("menuentry '").count(), 1);
        s.restore_boot(2).unwrap();
        assert_eq!(fs::read_to_string(s.boot.join("vmlinuz-1")).unwrap(), "one");
        assert!(!s.boot.join("vmlinuz-2").exists());
        assert_eq!(fs::read_to_string(s.boot.join("grub/grub.cfg")).unwrap(), CFG);
        fs::remove_dir_all(&dir).unwrap();
    }
}
