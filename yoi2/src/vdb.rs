// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! The installed-package database, `/var/db/pkg`, in Portage's own format
//! so that Portage stays usable on the same system (architecture C50).

use crate::index::Pkg;
use std::collections::HashSet;
use std::fs;
use std::io;
use std::path::{Path, PathBuf};

pub const VDB: &str = "var/db/pkg";

/// Marks an entry made only so that `pkg_preinst` can run: not installed.
pub const UNFINISHED: &str = ".yoi-unfinished";

/// Files of a vdb entry that yoi reads, and the index field each fills.
const FILES: [(&str, &str); 12] = [
    ("SLOT", "SLOT"),
    ("BUILD_ID", "BUILD_ID"),
    ("BUILD_TIME", "BUILD_TIME"),
    ("USE", "USE"),
    ("IUSE", "IUSE"),
    ("RDEPEND", "RDEPEND"),
    ("PDEPEND", "PDEPEND"),
    ("IDEPEND", "IDEPEND"),
    ("DESCRIPTION", "DESC"),
    ("LICENSE", "LICENSE"),
    ("repository", "REPO"),
    ("DEFINED_PHASES", "DEFINED_PHASES"),
];

/// One line of CONTENTS.
#[derive(Clone, Debug, PartialEq, Eq)]
pub enum Entry {
    Dir(String),
    Obj { path: String, md5: String, mtime: String },
    Sym { path: String, target: String, mtime: String },
}

impl Entry {
    pub fn path(&self) -> &str {
        match self {
            Entry::Dir(p) => p,
            Entry::Obj { path, .. } | Entry::Sym { path, .. } => path,
        }
    }

    pub fn line(&self) -> String {
        match self {
            Entry::Dir(p) => format!("dir {p}"),
            Entry::Obj { path, md5, mtime } => format!("obj {path} {md5} {mtime}"),
            Entry::Sym { path, target, mtime } => format!("sym {path} -> {target} {mtime}"),
        }
    }

    /// Parses one CONTENTS line. Paths may contain spaces: the fixed fields
    /// are taken from the end of the line.
    pub fn parse(line: &str) -> Option<Entry> {
        let (kind, rest) = line.split_once(' ')?;
        match kind {
            "dir" => Some(Entry::Dir(rest.to_string())),
            "obj" => {
                let (rest, mtime) = rest.rsplit_once(' ')?;
                let (path, md5) = rest.rsplit_once(' ')?;
                Some(Entry::Obj { path: path.into(), md5: md5.into(), mtime: mtime.into() })
            }
            "sym" => {
                let (rest, mtime) = rest.rsplit_once(' ')?;
                let (path, target) = rest.split_once(" -> ")?;
                Some(Entry::Sym { path: path.into(), target: target.into(), mtime: mtime.into() })
            }
            _ => None,
        }
    }
}

/// An installed package and where its vdb entry lives.
#[derive(Clone, Debug)]
pub struct Installed {
    pub pkg: Pkg,
    pub dir: PathBuf,
}

impl Installed {
    pub fn contents(&self) -> io::Result<Vec<Entry>> {
        read_contents(&self.dir.join("CONTENTS"))
    }

    /// Libraries of Portage's `REQUIRES` (what its programs are linked to) or
    /// `PROVIDES` file, each with its ABI: `x86_64:libz.so.1`.
    pub fn libs(&self, file: &str) -> HashSet<String> {
        let text = fs::read_to_string(self.dir.join(file)).unwrap_or_default();
        let mut abi = "";
        let mut out = HashSet::new();
        for w in text.split_whitespace() {
            match w.strip_suffix(':') {
                Some(a) => abi = a,
                None => {
                    out.insert(format!("{abi}:{w}"));
                }
            }
        }
        out
    }
}

pub fn read_contents(path: &Path) -> io::Result<Vec<Entry>> {
    match fs::read_to_string(path) {
        Ok(text) => Ok(text.lines().filter_map(Entry::parse).collect()),
        Err(e) if e.kind() == io::ErrorKind::NotFound => Ok(Vec::new()),
        Err(e) => Err(e),
    }
}

/// Reads every installed package under `root`.
pub fn read_all(root: &Path) -> io::Result<Vec<Installed>> {
    let base = root.join(VDB);
    let mut out = Vec::new();
    let cats = match fs::read_dir(&base) {
        Ok(c) => c,
        Err(e) if e.kind() == io::ErrorKind::NotFound => return Ok(out),
        Err(e) => return Err(e),
    };
    for cat in cats {
        let cat = cat?;
        if !cat.file_type()?.is_dir() {
            continue;
        }
        let cat_name = cat.file_name().to_string_lossy().into_owned();
        for pf in fs::read_dir(cat.path())? {
            let pf = pf?;
            let pf_name = pf.file_name().to_string_lossy().into_owned();
            // "-MERGING-foo" and similar are Portage's work directories.
            if pf_name.starts_with('-') || !pf.file_type()?.is_dir() {
                continue;
            }
            if let Some(p) = read_entry(&pf.path(), &cat_name, &pf_name)? {
                out.push(Installed { pkg: p, dir: pf.path() });
            }
        }
    }
    out.sort_by(|a, b| a.pkg.cpv.cmp(&b.pkg.cpv));
    Ok(out)
}

fn read_entry(dir: &Path, cat: &str, pf: &str) -> io::Result<Option<Pkg>> {
    let cpv = format!("{cat}/{pf}");
    if crate::version::Cpv::parse(&cpv).is_none() || dir.join(UNFINISHED).exists() {
        return Ok(None);
    }
    let mut p = Pkg::default();
    p.set("CPV", &cpv);
    for (file, key) in FILES {
        match fs::read_to_string(dir.join(file)) {
            Ok(v) => p.set(key, v.trim_end()),
            Err(e) if e.kind() == io::ErrorKind::NotFound => {}
            Err(e) => return Err(e),
        }
    }
    Ok(Some(p))
}

/// The next value of Portage's global merge counter (`COUNTER`).
pub fn next_counter(root: &Path) -> io::Result<u64> {
    let path = root.join("var/cache/edb/counter");
    // Portage keeps the last value there (and so does yoi): no vdb scan.
    if let Some(c) = fs::read_to_string(&path).ok().and_then(|c| c.trim().parse::<u64>().ok()) {
        return Ok(c + 1);
    }
    let mut max = 0;
    for i in read_all(root)? {
        if let Ok(c) = fs::read_to_string(i.dir.join("COUNTER")) {
            max = max.max(c.trim().parse().unwrap_or(0));
        }
    }
    Ok(max + 1)
}

/// Records `counter` as the last one used, as Portage does.
pub fn set_counter(root: &Path, counter: u64) -> io::Result<()> {
    let dir = root.join("var/cache/edb");
    fs::create_dir_all(&dir)?;
    fs::write(dir.join("counter"), counter.to_string())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn contents_lines_round_trip() {
        for line in [
            "dir /usr/share/doc/a b",
            "obj /usr/bin/my tool 0123456789abcdef0123456789abcdef 1700000000",
            "sym /usr/lib/libz.so -> libz.so.1 1700000000",
        ] {
            assert_eq!(Entry::parse(line).unwrap().line(), line);
        }
        assert_eq!(Entry::parse("obj /usr/bin/my tool x 1").unwrap().path(), "/usr/bin/my tool");
        assert!(Entry::parse("dev /dev/null").is_none());
    }

    #[test]
    fn reads_installed_packages() {
        let root = std::env::temp_dir().join(format!("yoi2-vdb-{}", std::process::id()));
        let d = root.join(VDB).join("dev-libs/foo-1.0-r1");
        fs::create_dir_all(&d).unwrap();
        fs::create_dir_all(root.join(VDB).join("dev-libs/-MERGING-foo-1.1")).unwrap();
        fs::write(d.join("SLOT"), "0/1\n").unwrap();
        fs::write(d.join("USE"), "ssl amd64\n").unwrap();
        fs::write(d.join("COUNTER"), "41").unwrap();
        fs::write(d.join("CONTENTS"), "dir /usr\nobj /usr/bin/foo aa 1\n").unwrap();
        let all = read_all(&root).unwrap();
        assert_eq!(all.len(), 1);
        assert_eq!(all[0].pkg.cpv, "dev-libs/foo-1.0-r1");
        assert_eq!(all[0].pkg.subslot(), "1");
        assert!(all[0].pkg.use_set().contains("ssl"));
        assert_eq!(all[0].contents().unwrap().len(), 2);
        assert_eq!(next_counter(&root).unwrap(), 42);
        set_counter(&root, 99).unwrap();
        assert_eq!(next_counter(&root).unwrap(), 100, "Portage's counter file, no scan");
        fs::remove_dir_all(root).unwrap();
    }
}
