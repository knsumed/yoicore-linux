// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! Portage's GPKG binary package format: an uncompressed tar holding
//! `<name>/gpkg-1`, `<name>/metadata.tar.zst`, `<name>/image.tar.zst`,
//! their `.sig` files and a `Manifest`.

use std::collections::BTreeMap;
use std::fs::File;
use std::io::{self, Read};
use std::path::Path;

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

/// Reads the metadata files (`metadata/SLOT`, `metadata/USE`...) of a gpkg.
pub fn read_metadata(path: &Path) -> io::Result<BTreeMap<String, Vec<u8>>> {
    let mut outer = tar::Archive::new(File::open(path)?);
    for entry in outer.entries()? {
        let entry = entry?;
        let name = entry.path()?.to_string_lossy().into_owned();
        match member_kind(&name) {
            Some("metadata") => {
                let mut inner = tar::Archive::new(zstd::Decoder::new(entry)?);
                let mut out = BTreeMap::new();
                for f in inner.entries()? {
                    let mut f = f?;
                    if !f.header().entry_type().is_file() {
                        continue;
                    }
                    let p = f.path()?.to_string_lossy().into_owned();
                    let key = p.strip_prefix("metadata/").unwrap_or(&p);
                    if key.is_empty() || key.contains('/') || key.contains("..") {
                        return Err(err(format!("{}: unsafe metadata member {p}", path.display())));
                    }
                    let key = key.to_string();
                    let mut data = Vec::new();
                    f.read_to_end(&mut data)?;
                    out.insert(key, data);
                }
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

/// Unpacks the image of a gpkg into `dest`: files end up in `dest/image/`.
/// Owners, modes and extended attributes (file capabilities) are kept.
///
/// Files get the numbers of the machine that built them; `dest/ids` has the
/// names, for `merge` to look up once the accounts of this system exist.
pub fn unpack_image(path: &Path, dest: &Path) -> io::Result<()> {
    let mut outer = tar::Archive::new(File::open(path)?);
    for entry in outer.entries()? {
        let entry = entry?;
        let name = entry.path()?.to_string_lossy().into_owned();
        match member_kind(&name) {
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
                            f.unpack_in(dest)?;
                        }
                    }
                }
                dirs.sort_by(|a, b| b.path_bytes().cmp(&a.path_bytes()));
                for mut d in dirs {
                    d.unpack_in(dest)?;
                }
                std::fs::write(dest.join("ids"), ids.into_iter().collect::<String>())?;
                return Ok(());
            }
            Some("unsupported") => {
                return Err(err(format!("{}: {name}: only zstd binpkgs are supported", path.display())));
            }
            _ => {}
        }
    }
    Err(err(format!("{}: no image archive (not a gpkg?)", path.display())))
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
    fn reads_metadata_and_unpacks_image() {
        let dir = std::env::temp_dir().join(format!("yoi2-gpkg-{}", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        let pkg = dir.join("foo-1.gpkg.tar");
        build::gpkg(
            &pkg,
            "foo-1",
            &[("SLOT", "0\n"), ("CATEGORY", "dev-libs\n")],
            &[("usr", None, 0), ("usr/bin", None, 0), ("usr/bin/foo", Some("hi"), 0o755),
              ("usr/bin/bar", Some("-> foo"), 0)],
        );
        let meta = read_metadata(&pkg).unwrap();
        assert_eq!(meta["SLOT"], b"0\n");
        assert_eq!(meta.len(), 2);
        let dest = dir.join("stage");
        unpack_image(&pkg, &dest).unwrap();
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
