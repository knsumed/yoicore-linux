// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! Earlier versions of the system (C99): `yoi update` keeps the system as it
//! was, GRUB can start it, `yoi rollback` goes back to it.
//!
//! The installer makes these Btrfs subvolumes: `@` (the system), `@home`,
//! `@log`, `@flatpak` and `@snapshots`; /boot is a file system of its own.
//! Version N is the subvolume `@snapshots/N`, writable so that it can start,
//! and /boot/yoi/N: its kernel, its initramfs, its grub.cfg and `info`.

use crate::world::Unfinished;
use std::collections::HashMap;
use std::ffi::{c_char, c_int, c_long, CString};
use std::fs;
use std::io::{self, Read};
use std::os::fd::{AsRawFd, FromRawFd, OwnedFd};
use std::os::unix::ffi::OsStrExt;
use std::os::unix::fs::{DirBuilderExt, MetadataExt};
use std::os::unix::process::CommandExt;
use std::path::{Path, PathBuf};
use std::process::Command;

const KEEP: usize = 5;
const TOP: &str = "/run/yoi/btrfs";
/// There from `yoi rollback` until the restart, which empties /run.
const GOING_BACK: &str = "/run/yoi/going-back";
/// Left free on /boot for the kernel of the update, and on the disk.
const BOOT_FREE: u64 = 200 << 20;
const DISK_FREE: u64 = 3 << 30;
/// Files take whole blocks, and the menu is written too.
const SLACK: u64 = 1 << 20;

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

/// On btrfs, whether each commit takes the contents of new files along: else
/// the names of files renamed into place reach the disk up to 30 s before what
/// is in them, and a power cut leaves empty files. Returns whether it changed
/// that. Only if `root` is a mount point: a directory of another system says
/// nothing about what its disk should do.
pub fn flush_on_commit(root: &Path, on: bool) -> bool {
    let known = fs::canonicalize(root).ok().zip(fs::read_to_string("/proc/self/mountinfo").ok());
    known.is_some_and(|(root, info)| flushes(&info, &root) == Some(!on)) && reconfigure(root, on).is_ok()
}

/// None: no btrfs is mounted there.
fn flushes(mountinfo: &str, root: &Path) -> Option<bool> {
    let f: Vec<&str> = mountinfo.lines().map(|l| l.split(' ').collect()).rfind(|f: &Vec<_>| f.get(4).map(Path::new) == Some(root))?;
    let dash = f.iter().position(|w| *w == "-")?;
    (f.get(dash + 1) == Some(&"btrfs")).then(|| f.last().is_some_and(|o| o.split(',').any(|o| o == "flushoncommit")))
}

/// Not `mount -o remount`: it would also apply what fstab says by now.
fn reconfigure(root: &Path, on: bool) -> io::Result<()> {
    unsafe extern "C" {
        fn syscall(number: c_long, ...) -> c_long;
    }
    // The same numbers on every architecture.
    const FSCONFIG: c_long = 431;
    const FSPICK: c_long = 433;
    const AT_FDCWD: c_int = -100;
    const CLOEXEC: c_int = 1;
    const SET_FLAG: c_int = 0;
    const RECONFIGURE: c_int = 7;
    let none = std::ptr::null::<c_char>();
    let path = CString::new(root.as_os_str().as_bytes())?;
    let option = if on { c"flushoncommit" } else { c"noflushoncommit" };
    let done = |r: c_long| if r < 0 { Err(io::Error::last_os_error()) } else { Ok(r as c_int) };
    // SAFETY: C strings that outlive the calls, and a descriptor that is ours.
    unsafe {
        let fs = OwnedFd::from_raw_fd(done(syscall(FSPICK, AT_FDCWD, path.as_ptr(), CLOEXEC))?);
        done(syscall(FSCONFIG, fs.as_raw_fd(), SET_FLAG, option.as_ptr(), none, 0 as c_int))?;
        done(syscall(FSCONFIG, fs.as_raw_fd(), RECONFIGURE, none, none, 0 as c_int)).map(|_| ())
    }
}

/// Packages of an update, downloaded and unpacked: the versions do not keep
/// them.
fn drop_downloads(system: &Path) {
    for dir in ["pkgs", "stage"].map(|d| system.join("var/cache/yoi").join(d)) {
        // An absolute link leads to the system that runs.
        if fs::canonicalize(&dir).is_ok_and(|real| real.starts_with(system)) {
            let _ = fs::remove_dir_all(&dir);
        }
    }
}

/// The free space where `p` is.
pub fn free(p: &Path) -> Result<u64, String> {
    let out = cmd("df", &["--block-size=1", "--output=avail", &p.to_string_lossy()])?;
    out.lines().last().and_then(|l| l.trim().parse().ok()).ok_or_else(|| format!("df: {out}"))
}

fn sizes(files: &[PathBuf]) -> u64 {
    files.iter().filter_map(|f| f.metadata().ok()).map(|m| m.len()).sum()
}

fn cmd(program: &str, args: &[&str]) -> Result<String, String> {
    // A group of its own: Ctrl-C does not reach it, yoi decides when to stop.
    let out = Command::new(program).args(args).process_group(0).output().map_err(|e| format!("{program}: {e}"))?;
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

    /// The files of /boot that a version keeps.
    fn in_use(&self) -> Result<Vec<PathBuf>, String> {
        let mut all = files(&self.boot)?;
        all.push(self.boot.join("grub/grub.cfg"));
        Ok(all)
    }

    /// The same file in another version than `id`, the newest.
    fn copy_of(&self, f: &Path, id: u32) -> Option<PathBuf> {
        let others = self.numbers().into_iter().rev().filter(|n| *n != id);
        others.map(|n| self.kept(n).join(f.file_name().unwrap())).find(|c| same(c, f))
    }

    /// The files of version `id`, and where each goes.
    fn to_restore(&self, id: u32) -> Result<Vec<(PathBuf, PathBuf)>, String> {
        let kept = files(&self.kept(id))?.into_iter().filter(|f| !f.ends_with("info"));
        Ok(kept.map(|f| {
            let name = f.file_name().unwrap();
            let to = if name == "grub.cfg" { self.boot.join("grub/grub.cfg") } else { self.boot.join(name) };
            (f, to)
        }).collect())
    }

    /// What /boot must have free to go back to version `id`.
    fn need_for(&self, id: u32) -> Result<u64, String> {
        let mut new = self.in_use()?;
        new.retain(|f| self.copy_of(f, 0).is_none());
        new.extend(self.to_restore(id)?.into_iter().filter(|(from, to)| !same(from, to)).map(|(from, _)| from));
        Ok(sizes(&new))
    }

    /// `info` comes last: without it the version does not count.
    fn save_boot(&self, id: u32, reason: &str) -> Result<(), String> {
        let dir = self.kept(id);
        fs::create_dir_all(&dir).map_err(text(&dir))?;
        for f in &self.in_use()? {
            let name = f.file_name().unwrap();
            // A link to the copy of another version, never to the file in use:
            // that one may be written again in place.
            match self.copy_of(f, id) {
                Some(c) => fs::hard_link(&c, dir.join(name)).map_err(text(&c))?,
                None => copy(f, &dir.join(name))?,
            }
        }
        let info = dir.join("info");
        fs::write(&info, format!("{}  {reason}\n", cmd("date", &["+%Y-%m-%d %H:%M"])?)).map_err(text(&info))
    }

    fn restore_boot(&self, id: u32) -> Result<(), String> {
        let dir = self.kept(id);
        for (f, to) in self.to_restore(id)? {
            copy(&f, &to)?;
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

    /// The bytes of /boot that only these versions hold.
    fn only_in(&self, ids: &[u32]) -> Result<u64, String> {
        let mut links = HashMap::new();
        for f in ids.iter().map(|id| files(&self.kept(*id))).collect::<Result<Vec<_>, _>>()?.into_iter().flatten() {
            let m = f.metadata().map_err(text(&f))?;
            links.entry(m.ino()).or_insert((m.nlink(), m.len())).0 -= 1;
        }
        Ok(links.values().filter(|l| l.0 == 0).map(|l| l.1).sum())
    }

    /// Deletes what a cut left behind, then the oldest versions until `keep`
    /// remain and there is room: on /boot, and on the disk. The last one stays
    /// when only the disk is full: it holds almost nothing of its own.
    fn make_room(&self, keep: usize, spare: &[u32], boot: &dyn Fn() -> Result<u64, String>, disk: u64) -> Result<(), String> {
        let whole: Vec<u32> = self.list().iter().map(|v| v.0).collect();
        for id in self.numbers().into_iter().filter(|n| !whole.contains(n)) {
            self.delete(id)?;
        }
        let room = || Ok::<bool, String>(free(&self.boot)? >= boot()? && free(&self.top)? >= disk);
        // shortcut: how much of the disk a version holds is not known before it
        // is gone; btrfs quotas would tell.
        let may_go: Vec<u32> = whole.iter().copied().filter(|n| !spare.contains(n)).collect();
        if free(&self.boot)? + self.only_in(&may_go)? < boot()? {
            return Err("/boot is nearly full, and deleting earlier versions would not be enough".into());
        }
        let mut left = whole.len();
        for id in may_go {
            if left <= keep && room()? {
                return Ok(());
            }
            if left == 1 && free(&self.top)? < disk {
                return Err(format!("the disk is nearly full ({} GiB must be free)", disk >> 30));
            }
            self.delete(id)?;
            // The space comes back later otherwise; waiting takes up to half a minute.
            if !room()? {
                cmd("btrfs", &["subvolume", "sync", &self.top.to_string_lossy()])?;
            }
            left -= 1;
        }
        if room()? { Ok(()) } else { Err("the disk or /boot is nearly full".into()) }
    }

    /// Before a download of `size` bytes: `take` comes after it, and a disk that
    /// the earlier versions have filled would never get that far.
    pub fn make_room_for(&self, size: u64, spare: Option<u32>) -> Result<(), String> {
        self.make_room(KEEP, &spare.into_iter().collect::<Vec<_>>(), &|| Ok(0), size + DISK_FREE)
    }

    /// Deletes all versions but the newest, and waits for the space.
    pub fn keep_newest(&self, spare: Option<u32>) -> Result<(), String> {
        self.make_room(1, &spare.into_iter().collect::<Vec<_>>(), &|| Ok(0), 0)?;
        cmd("btrfs", &["subvolume", "sync", &self.top.to_string_lossy()]).map(|_| ())
    }

    /// Keeps the system as it is now.
    pub fn take(&self, reason: &str) -> Result<u32, String> {
        self.make_room(KEEP - 1, &[], &|| Ok(sizes(&files(&self.boot)?) + BOOT_FREE), DISK_FREE)?;
        let id = self.next();
        self.save_boot(id, reason)?;
        self.entry(id, "").ok_or("grub.cfg has no entry that can be copied")?;
        let from = self.top.join("@");
        cmd("btrfs", &["subvolume", "snapshot", &from.to_string_lossy(), &self.subvolume(id).to_string_lossy()])?;
        drop_downloads(&self.subvolume(id));
        self.write_menu()?;
        Ok(id)
    }

    /// Also from the versions that an older yoi made with them.
    pub fn drop_downloads(&self) {
        let versions = self.numbers().into_iter().map(|n| self.subvolume(n));
        versions.chain([self.top.join("@")]).for_each(|s| drop_downloads(&s));
    }

    /// The next start uses version `id`; the system of now becomes a version
    /// too.  Cut at any moment, the menu still starts version `id`.
    pub fn go_back(&self, id: u32, running: Option<u32>) -> Result<u32, String> {
        let spare: Vec<u32> = running.into_iter().chain([id]).collect();
        self.make_room(KEEP, &spare, &|| Ok(self.need_for(id)? + SLACK), 0)?;
        let (system, new) = (self.top.join("@"), self.top.join("@new"));
        if new.exists() {
            cmd("btrfs", &["subvolume", "delete", &new.to_string_lossy()])?;
        }
        cmd("btrfs", &["subvolume", "snapshot", &self.subvolume(id).to_string_lossy(), &new.to_string_lossy()])?;
        // What it says of the packages is true of this version; the rest is not.
        let left = Unfinished::read(&new).map_err(text(&new))?.unwrap_or_default();
        Unfinished { packages: left.packages, ..Default::default() }.write(&new).map_err(text(&new))?;
        let now = self.next();
        self.save_boot(now, &format!("before going back to {id}"))?;
        fs::rename(&system, self.subvolume(now)).map_err(text(&system))?;
        fs::rename(&new, &system).map_err(text(&new))?;
        self.write_menu()?;
        self.restore_boot(id)?;
        cmd("sync", &[])?;
        drop_downloads(&self.subvolume(now));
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
    fn where_commits_take_the_files_along() {
        let info = "25 1 0:22 /@ / rw,noatime shared:1 - btrfs /dev/vda4 rw,compress=zstd:3,subvol=/@\n\
            30 25 8:3 / /boot rw - ext4 /dev/vda3 rw\n31 25 0:22 /x /mnt rw - btrfs /dev/vda4 rw,flushoncommit,subvol=/x\n";
        let at = |p: &str| flushes(info, Path::new(p));
        assert_eq!([at("/"), at("/boot"), at("/mnt"), at("/mnt/root")], [Some(false), None, Some(true), None]);
        assert!(!flush_on_commit(Path::new("/proc"), true));
    }

    #[test]
    fn versions_lose_only_their_own_downloads() {
        let dir = fs::canonicalize(std::env::temp_dir()).unwrap().join(format!("yoi-downloads-{}", std::process::id()));
        let _ = fs::remove_dir_all(&dir);
        let s = Store { top: dir.join("top"), boot: dir.join("boot") };
        let cache = |system: PathBuf| system.join("var/cache");
        for system in [s.subvolume(1), dir.join("running")] {
            fs::create_dir_all(cache(system).join("yoi/pkgs/a")).unwrap();
        }
        fs::create_dir_all(s.subvolume(2).join("var")).unwrap();
        std::os::unix::fs::symlink(cache(dir.join("running")), cache(s.subvolume(2))).unwrap();
        s.drop_downloads();
        assert!(cache(s.subvolume(1)).join("yoi").exists() && !cache(s.subvolume(1)).join("yoi/pkgs").exists());
        assert!(cache(dir.join("running")).join("yoi/pkgs/a").exists());
        fs::remove_dir_all(&dir).unwrap();
    }

    #[test]
    fn a_full_disk_leaves_the_last_version() {
        let dir = std::env::temp_dir().join(format!("yoi-fulldisk-{}", std::process::id()));
        let _ = fs::remove_dir_all(&dir);
        let s = Store { top: dir.join("top"), boot: dir.join("boot") };
        fs::create_dir_all(s.boot.join("grub")).unwrap();
        fs::write(s.boot.join("grub/grub.cfg"), CFG).unwrap();
        fs::create_dir_all(s.subvolume(3)).unwrap();
        s.save_boot(3, "before an update").unwrap();
        let e = s.make_room(KEEP - 1, &[], &|| Ok(0), u64::MAX).unwrap_err();
        assert!(e.contains("the disk is nearly full") && s.list().len() == 1, "{e}");
        fs::remove_dir_all(&dir).unwrap();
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
        let inode = |p: PathBuf| fs::metadata(p).unwrap().ino();
        let info = s.kept(1).join("info").metadata().unwrap().len();
        assert_eq!(s.only_in(&[1]).unwrap(), info);
        assert_eq!(s.only_in(&[1, 2]).unwrap(), 2 * info + ("one".len() + CFG.len()) as u64);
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
        // Going back copies the new kernel and menu into a version, and the
        // old ones to their place.
        assert_eq!(s.need_for(2).unwrap(), ("changed".len() + "two".len() + "new".len() + "one".len() + CFG.len()) as u64);
        s.save_boot(4, "again").unwrap();
        assert_eq!(s.need_for(2).unwrap(), ("one".len() + CFG.len()) as u64);
        s.restore_boot(2).unwrap();
        assert_eq!(fs::read_to_string(s.boot.join("vmlinuz-1")).unwrap(), "one");
        assert!(!s.boot.join("vmlinuz-2").exists());
        assert_eq!(fs::read_to_string(s.boot.join("grub/grub.cfg")).unwrap(), CFG);
        fs::remove_dir_all(&dir).unwrap();
    }
}
