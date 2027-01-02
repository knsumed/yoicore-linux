// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! Portage's GPKG binary package format: an uncompressed tar holding
//! `<name>/gpkg-1`, `<name>/metadata.tar.zst`, `<name>/image.tar.zst`,
//! their `.sig` files and a `Manifest`.

use md5::{Digest, Md5};
use std::collections::{BTreeMap, HashMap, HashSet};
use std::fs::File;
use std::io::{self, Read, Write};
use std::os::unix::fs::{fchown, lchown, symlink, MetadataExt, OpenOptionsExt, PermissionsExt};
use std::path::{Component, Path, PathBuf};
use std::time::{Duration, UNIX_EPOCH};

fn err(msg: String) -> io::Error {
    io::Error::new(io::ErrorKind::InvalidData, msg)
}

/// Which inner archive a container member is.
fn member_kind(name: &str) -> Option<&'static str> {
    let base = name.rsplit('/').next()?;
    if base == "metadata.tar.zst" {
        Some("metadata")
    } else if base == "image.tar.zst" {
        Some("image")
    } else if base.starts_with("metadata.tar.") || base.starts_with("image.tar.") {
        if base.ends_with(".sig") { None } else { Some("unsupported") }
    } else {
        None
    }
}

/// A metadata file of our builders (images-step.sh): the MD5 of every file of
/// the image, as md5sum prints them, so that nobody has to work them out again.
/// Signed with the package. Not part of the package database, whose CONTENTS
/// has the same.
const SUMS: &str = "yoi.md5";

/// Reads the metadata files (`metadata/SLOT`, `metadata/USE`...) of a gpkg.
pub fn read_metadata(path: &Path) -> io::Result<BTreeMap<String, Vec<u8>>> {
    let mut outer = tar::Archive::new(File::open(path)?);
    for entry in outer.entries()? {
        let entry = entry?;
        let name = entry.path()?.to_string_lossy().into_owned();
        match member_kind(&name) {
            Some("metadata") => {
                let mut out = metadata(entry).map_err(|e| io::Error::new(e.kind(), format!("{}: {e}", path.display())))?;
                out.remove(SUMS);
                return Ok(out);
            }
            Some("unsupported") => {
                return Err(err(format!("{}: {name}: only zstd binpkgs are supported", path.display())));
            }
            _ => {}
        }
    }
    Err(err(format!("{}: no metadata archive (not a gpkg?)", path.display())))
}

fn metadata(member: impl Read) -> io::Result<BTreeMap<String, Vec<u8>>> {
    let mut inner = tar::Archive::new(zstd::Decoder::new(member)?);
    let mut out = BTreeMap::new();
    for f in inner.entries()? {
        let mut f = f?;
        if !f.header().entry_type().is_file() {
            continue;
        }
        let p = f.path()?.to_string_lossy().into_owned();
        let key = p.strip_prefix("metadata/").unwrap_or(&p);
        if key.is_empty() || key.contains('/') || key.contains("..") {
            return Err(err(format!("unsafe metadata member {p}")));
        }
        let key = key.to_string();
        let mut data = Vec::new();
        f.read_to_end(&mut data)?;
        out.insert(key, data);
    }
    Ok(out)
}

/// The lines of [`SUMS`]: `<md5>  ./usr/bin/foo`. Another line is left out,
/// also md5sum's own way to write a strange name: that file is hashed here.
fn sums(data: &[u8]) -> HashMap<String, String> {
    let line = |l: &str| {
        let (sum, path) = l.split_once("  .")?;
        let right = sum.len() == 32 && sum.bytes().all(|b| matches!(b, b'0'..=b'9' | b'a'..=b'f'));
        (right && path.starts_with('/')).then(|| (path.to_string(), sum.to_string()))
    };
    String::from_utf8_lossy(data).lines().filter_map(line).collect()
}

/// Unpacks the image of a gpkg into `dest`: files end up in `dest/image/`.
/// Owners, modes and extended attributes (file capabilities) are kept.
///
/// Files get the numbers of the machine that built them; `dest/ids` has the
/// names, for `merge` to look up once the accounts of this system exist.
/// Returns the MD5 of the files, by their path in the image; some can be
/// missing.
pub fn unpack_image(path: &Path, dest: &Path) -> io::Result<HashMap<String, String>> {
    let mut outer = tar::Archive::new(File::open(path)?);
    let mut known = HashMap::new();
    for entry in outer.entries()? {
        let entry = entry?;
        let name = entry.path()?.to_string_lossy().into_owned();
        match member_kind(&name) {
            Some("metadata") => known = metadata(entry)?.get(SUMS).map(|s| sums(s)).unwrap_or_default(),
            Some("image") => {
                let mut inner = tar::Archive::new(zstd::Decoder::new(entry)?);
                inner.set_preserve_permissions(true);
                inner.set_preserve_ownerships(is_root());
                inner.set_unpack_xattrs(true);
                inner.set_preserve_mtime(true);
                inner.set_overwrite(true);
                // As tar::Archive::unpack: directories last, a read-only
                // one would refuse its files. unpack_in skips members that
                // leave `dest`.
                std::fs::create_dir_all(dest)?;
                let mut quick = Quick::new(dest, known)?;
                let mut dirs = Vec::new();
                let mut ids = std::collections::BTreeSet::new();
                for f in inner.entries()? {
                    let mut f = f?;
                    let h = f.header();
                    for (kind, id, name) in [("u", h.uid(), h.username()), ("g", h.gid(), h.groupname())] {
                        if let (Ok(id), Ok(Some(name))) = (id, name) && id != 0 && !name.is_empty() {
                            ids.insert(format!("{kind} {id} {name}\n"));
                        }
                    }
                    match f.header().entry_type() {
                        tar::EntryType::Directory => dirs.push(f),
                        // Neither CONTENTS nor the tar crate has them.
                        tar::EntryType::Fifo | tar::EntryType::Char | tar::EntryType::Block => {
                            let p = f.path()?.display().to_string();
                            return Err(err(format!("{}: {p:?} is a device or a FIFO: not supported", path.display())));
                        }
                        _ => {
                            if !quick.unpack(&mut f)? {
                                quick.sums.remove(&image_path(&f.path()?));
                                f.unpack_in(dest)?;
                            }
                        }
                    }
                }
                dirs.sort_by(|a, b| b.path_bytes().cmp(&a.path_bytes()));
                for mut d in dirs {
                    if !quick.unpack(&mut d)? {
                        d.unpack_in(dest)?;
                    }
                }
                std::fs::write(dest.join("ids"), ids.into_iter().collect::<String>())?;
                return Ok(quick.sums);
            }
            Some("unsupported") => {
                return Err(err(format!("{}: {name}: only zstd binpkgs are supported", path.display())));
            }
            _ => {}
        }
    }
    Err(err(format!("{}: no image archive (not a gpkg?)", path.display())))
}

/// `image/usr/bin/foo` is `/usr/bin/foo`.
fn image_path(member: &Path) -> String {
    member.strip_prefix("image").map(|p| format!("/{}", p.display())).unwrap_or_default()
}

/// Writes the usual members itself: the tar crate looks up every directory
/// above a file again for each file, which was more work than the files.
struct Quick<'a> {
    dest: &'a Path,
    /// Made here, so these are directories and not links to elsewhere.
    dirs: HashSet<PathBuf>,
    /// The owner that new files have.
    owner: (u64, u64),
    known: HashMap<String, String>,
    sums: HashMap<String, String>,
    buf: Vec<u8>,
}

impl Quick<'_> {
    fn new(dest: &Path, known: HashMap<String, String>) -> io::Result<Quick<'_>> {
        let m = std::fs::symlink_metadata(dest)?;
        let owner = (m.uid().into(), m.gid().into());
        let dirs = HashSet::from([PathBuf::new()]);
        Ok(Quick { dest, dirs, owner, known, sums: HashMap::new(), buf: vec![0; 1 << 17] })
    }

    /// Makes `dir` and those above it; false if something else made one.
    fn make(&mut self, dir: &Path) -> io::Result<bool> {
        if self.dirs.contains(dir) {
            return Ok(true);
        }
        if !dir.parent().map_or(Ok(false), |up| self.make(up))? {
            return Ok(false);
        }
        match std::fs::create_dir(self.dest.join(dir)) {
            Ok(()) => Ok(self.dirs.insert(dir.to_path_buf())),
            Err(e) if e.kind() == io::ErrorKind::AlreadyExists => Ok(false),
            Err(e) => Err(e),
        }
    }

    /// False, with nothing read of `f`: this member is for the tar crate.
    fn unpack(&mut self, f: &mut tar::Entry<impl Read>) -> io::Result<bool> {
        let rel = f.path()?.into_owned();
        let kind = f.header().entry_type();
        let plain = rel.components().all(|c| matches!(c, Component::Normal(_)));
        let old_dir = kind.is_file() && f.path_bytes().ends_with(b"/");
        // Extensions can be attributes, or another size.
        if !(kind.is_file() || kind.is_symlink() || kind.is_dir()) || !plain || old_dir || f.pax_extensions()?.is_some() {
            return Ok(false);
        }
        let dir = if kind.is_dir() { Some(rel.as_path()) } else { rel.parent() };
        if !dir.map_or(Ok(false), |d| self.make(d))? {
            return Ok(false);
        }
        let to = self.dest.join(&rel);
        let named = |e: io::Error| io::Error::new(e.kind(), format!("{}: {e}", to.display()));
        let (h, size) = (f.header(), f.size());
        let (uid, gid, mode, mtime) = (h.uid()?, h.gid()?, h.mode()?, h.mtime()?.max(1));
        let id = |n: u64| u32::try_from(n).map_err(|_| err(format!("{}: user or group {n}", rel.display())));
        let own = (is_root() && (uid, gid) != self.owner).then_some((id(uid)?, id(gid)?));
        if kind.is_symlink() {
            let Some(target) = f.link_name()?.filter(|l| !l.as_os_str().is_empty()) else { return Ok(false) };
            if let Err(e) = symlink(&target, &to) {
                return if e.kind() == io::ErrorKind::AlreadyExists { Ok(false) } else { Err(named(e)) };
            }
            if let Some((u, g)) = own {
                lchown(&to, Some(u), Some(g)).map_err(named)?;
            }
            let date = filetime::FileTime::from_unix_time(mtime as i64, 0);
            filetime::set_symlink_file_times(&to, date, date).map_err(named)?;
            return Ok(true);
        }
        let mode = mode & 0o7777;
        if kind.is_dir() {
            if let Some((u, g)) = own {
                lchown(&to, Some(u), Some(g)).map_err(named)?;
            }
            std::fs::set_permissions(&to, std::fs::Permissions::from_mode(mode)).map_err(named)?;
            filetime::set_file_mtime(&to, filetime::FileTime::from_unix_time(mtime as i64, 0)).map_err(named)?;
            return Ok(true);
        }
        let mut out = match File::options().write(true).create_new(true).mode(mode & 0o755).open(&to) {
            Err(e) if e.kind() == io::ErrorKind::AlreadyExists => return Ok(false),
            r => r.map_err(named)?,
        };
        let path = image_path(&rel);
        let known = self.known.remove(&path);
        let (mut sum, mut left) = (Md5::new(), size);
        while left > 0 {
            let want = self.buf.len().min(usize::try_from(left).unwrap_or(usize::MAX));
            let n = f.read(&mut self.buf[..want])?;
            if n == 0 {
                return Err(err(format!("{}: the package ends in the middle of it", rel.display())));
            }
            if known.is_none() {
                sum.update(&self.buf[..n]);
            }
            out.write_all(&self.buf[..n]).map_err(named)?;
            left -= n as u64;
        }
        let date = UNIX_EPOCH + Duration::from_secs(mtime);
        out.set_times(std::fs::FileTimes::new().set_accessed(date).set_modified(date)).map_err(named)?;
        // The owner first: a change of owner takes the setuid bit away.
        if let Some((u, g)) = own {
            fchown(&out, Some(u), Some(g)).map_err(named)?;
        }
        if mode & !0o755 != 0 || own.is_some() {
            out.set_permissions(std::fs::Permissions::from_mode(mode)).map_err(named)?;
        }
        self.sums.insert(path, known.unwrap_or_else(|| crate::merge::hex(&sum.finalize())));
        Ok(true)
    }
}

pub fn is_root() -> bool {
    // SAFETY: geteuid has no preconditions and cannot fail.
    unsafe { geteuid() == 0 }
}

unsafe extern "C" {
    fn geteuid() -> u32;
}

/// Builds a gpkg; used by the tests only.
#[doc(hidden)]
pub mod build {
    use std::io::Write;
    use std::path::Path;

    /// `files`: (path under image/, content, mode); a content starting with
    /// "->" makes a symbolic link, "|" a FIFO; `None` makes a directory.
    pub fn gpkg(
        out: &Path,
        basename: &str,
        metadata: &[(&str, &str)],
        files: &[(&str, Option<&str>, u32)],
    ) {
        gpkg_signed(out, basename, metadata, files, &|m| m.to_vec())
    }

    /// Same, with a Manifest of the members passed through `sign`.
    pub fn gpkg_signed(
        out: &Path,
        basename: &str,
        metadata: &[(&str, &str)],
        files: &[(&str, Option<&str>, u32)],
        sign: &dyn Fn(&[u8]) -> Vec<u8>,
    ) {
        let meta = {
            let mut t = tar::Builder::new(Vec::new());
            dir(&mut t, "metadata");
            for (k, v) in metadata {
                file(&mut t, &format!("metadata/{k}"), v.as_bytes(), 0o644);
            }
            zstd::encode_all(&t.into_inner().unwrap()[..], 3).unwrap()
        };
        let image = {
            let mut t = tar::Builder::new(Vec::new());
            dir(&mut t, "image");
            for (p, content, mode) in files {
                let p = format!("image/{p}");
                match content {
                    None => dir(&mut t, &p),
                    Some("|") => {
                        let mut h = tar::Header::new_gnu();
                        h.set_entry_type(tar::EntryType::Fifo);
                        h.set_size(0);
                        t.append_data(&mut h, &p, std::io::empty()).unwrap();
                    }
                    Some(c) if c.starts_with("->") => {
                        let mut h = tar::Header::new_gnu();
                        h.set_entry_type(tar::EntryType::Symlink);
                        h.set_size(0);
                        h.set_mode(0o777);
                        h.set_mtime(1_700_000_000);
                        h.set_uid(0);
                        h.set_gid(0);
                        t.append_link(&mut h, &p, c[2..].trim()).unwrap();
                    }
                    Some(c) => file(&mut t, &p, c.as_bytes(), *mode),
                }
            }
            zstd::encode_all(&t.into_inner().unwrap()[..], 3).unwrap()
        };
        let members: [(&str, &[u8]); 3] =
            [("gpkg-1", b""), ("metadata.tar.zst", &meta), ("image.tar.zst", &image)];
        let mut manifest = String::new();
        for (n, d) in members {
            use sha2::Digest;
            manifest += &format!(
                "DATA {n} {} SHA512 {}\n",
                d.len(),
                crate::merge::hex(&sha2::Sha512::digest(d))
            );
        }
        let mut t = tar::Builder::new(std::fs::File::create(out).unwrap());
        for (n, d) in members {
            file(&mut t, &format!("{basename}/{n}"), d, 0o644);
        }
        file(&mut t, &format!("{basename}/Manifest"), &sign(manifest.as_bytes()), 0o644);
        t.into_inner().unwrap().flush().unwrap();
    }

    fn dir<W: Write>(t: &mut tar::Builder<W>, path: &str) {
        let mut h = tar::Header::new_gnu();
        h.set_entry_type(tar::EntryType::Directory);
        h.set_size(0);
        h.set_mode(0o755);
        h.set_mtime(1_700_000_000);
        h.set_uid(0);
        h.set_gid(0);
        t.append_data(&mut h, path, std::io::empty()).unwrap();
    }

    fn file<W: Write>(t: &mut tar::Builder<W>, path: &str, data: &[u8], mode: u32) {
        let mut h = tar::Header::new_gnu();
        h.set_size(data.len() as u64);
        h.set_mode(mode);
        h.set_mtime(1_700_000_000);
        h.set_uid(0);
        h.set_gid(0);
        t.append_data(&mut h, path, data).unwrap();
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn usual_members_are_written_as_the_tar_crate_does() {
        let dir = std::env::temp_dir().join(format!("yoi2-quick-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(dir.join("out")).unwrap();
        let mut t = tar::Builder::new(Vec::new());
        let add = |t: &mut tar::Builder<Vec<u8>>, kind: tar::EntryType, path: &str, mode: u32, data: &str| {
            let mut h = tar::Header::new_gnu();
            h.set_entry_type(kind);
            h.set_mode(mode);
            h.set_mtime(1_700_000_000);
            let me = std::fs::metadata(&dir).unwrap();
            h.set_uid(me.uid().into());
            h.set_gid(me.gid().into());
            if matches!(kind, tar::EntryType::Symlink | tar::EntryType::Link) {
                h.set_size(0);
                t.append_link(&mut h, path, data).unwrap();
            } else {
                h.set_size(data.len() as u64);
                t.append_data(&mut h, path, data.as_bytes()).unwrap();
            }
        };
        use tar::EntryType as T;
        add(&mut t, T::Directory, "image/usr", 0o750, "");
        add(&mut t, T::Regular, "image/usr/bin/su", 0o4711, "su");
        add(&mut t, T::Regular, "image/usr/group", 0o664, "twice");
        add(&mut t, T::Regular, "image/usr/group", 0o664, "twice, the last counts");
        add(&mut t, T::Symlink, "image/usr/link", 0o777, "bin");
        add(&mut t, T::Regular, "image/usr/link/through", 0o600, "inside");
        add(&mut t, T::Link, "image/usr/hard", 0o4711, "image/usr/bin/su");
        add(&mut t, T::Symlink, "image/usr/out", 0o777, dir.join("out").to_str().unwrap());
        let good = t.get_ref().clone();
        let unpack = |tar: Vec<u8>, known: &str, to: &str| {
            let to = dir.join(to);
            std::fs::create_dir_all(&to).unwrap();
            let mut quick = Quick::new(&to, sums(known.as_bytes())).unwrap();
            let mut a = tar::Archive::new(&tar[..]);
            a.set_preserve_permissions(true);
            a.set_overwrite(true);
            let (mut usual, mut others) = (0, 0);
            for f in a.entries()? {
                let mut f = f?;
                if quick.unpack(&mut f)? {
                    usual += 1;
                } else {
                    quick.sums.remove(&image_path(&f.path()?));
                    f.unpack_in(&to)?;
                    others += 1;
                }
            }
            io::Result::Ok((usual, others, quick.sums))
        };
        let (usual, others, got) = unpack(good.clone(), "", "a").unwrap();
        assert_eq!((usual, others), (5, 3), "the second file, the one through a link, the hard link");
        let at = |p: &str| dir.join("a/image/usr").join(p);
        let mode = |p: &str| std::fs::metadata(at(p)).unwrap().mode() & 0o7777;
        assert_eq!((mode(""), mode("bin/su"), mode("group"), mode("hard")), (0o750, 0o4711, 0o664, 0o4711));
        assert_eq!(std::fs::symlink_metadata(at("link")).unwrap().mtime(), 1_700_000_000);
        assert_eq!(std::fs::metadata(at("bin/su")).unwrap().mtime(), 1_700_000_000);
        assert_eq!(std::fs::read_to_string(at("group")).unwrap(), "twice, the last counts");
        assert_eq!(std::fs::read_to_string(at("bin/through")).unwrap(), "inside");
        assert_eq!(got.len(), 1, "{got:?}");
        assert_eq!(got["/usr/bin/su"], "0b180078d994cb2b5ed89d7ce8e7eea2");

        // Sums that came with the package, and lines that are not.
        let (a, b) = ("a".repeat(32), "b".repeat(32));
        let known = format!("{a}  ./usr/bin/su\n\\{b}  ./usr/group\n{b}  usr/group\n");
        let (_, _, got) = unpack(good.clone(), &known, "b").unwrap();
        assert_eq!(got["/usr/bin/su"], a);

        // Never through a link that leaves the directory.
        add(&mut t, T::Regular, "image/usr/out/stolen", 0o644, "x");
        assert!(unpack(t.into_inner().unwrap(), "", "c").is_err());
        assert!(!dir.join("out/stolen").exists());
        // A file that is cut off.
        assert!(unpack(good[..1024 + 1].to_vec(), "", "d").is_err());
        std::fs::remove_dir_all(dir).unwrap();
    }

    #[test]
    fn reads_metadata_and_unpacks_image() {
        let dir = std::env::temp_dir().join(format!("yoi2-gpkg-{}", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        let pkg = dir.join("foo-1.gpkg.tar");
        build::gpkg(
            &pkg,
            "foo-1",
            &[("SLOT", "0\n"), ("CATEGORY", "dev-libs\n"), (SUMS, "0123456789abcdef0123456789abcdef  ./usr/bin/foo\n")],
            &[("usr", None, 0), ("usr/bin", None, 0), ("usr/bin/foo", Some("hi"), 0o755),
              ("usr/bin/bar", Some("-> foo"), 0)],
        );
        let meta = read_metadata(&pkg).unwrap();
        assert_eq!(meta["SLOT"], b"0\n");
        assert_eq!(meta.len(), 2, "without the sums: CONTENTS has them");
        let dest = dir.join("stage");
        let sums = unpack_image(&pkg, &dest).unwrap();
        assert_eq!(sums["/usr/bin/foo"], "0123456789abcdef0123456789abcdef", "as the package says");
        assert_eq!(std::fs::read_to_string(dest.join("image/usr/bin/foo")).unwrap(), "hi");
        assert_eq!(std::fs::read_link(dest.join("image/usr/bin/bar")).unwrap(), Path::new("foo"));
        // Would become an empty regular file.
        build::gpkg(&pkg, "foo-1", &[("SLOT", "0\n")], &[("run", None, 0), ("run/pipe", Some("|"), 0)]);
        let e = unpack_image(&pkg, &dir.join("stage2")).unwrap_err().to_string();
        assert!(e.contains("run/pipe") && e.contains("FIFO"), "{e}");
        std::fs::write(dir.join("junk.tar"), b"").unwrap();
        assert!(read_metadata(&dir.join("junk.tar")).is_err());
        std::fs::remove_dir_all(dir).unwrap();
    }
}
