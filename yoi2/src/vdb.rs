// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! The installed-package database, `/var/db/pkg`, in Portage's own format
//! so that Portage stays usable on the same system (architecture C50).

use crate::index::{put_str, Pkg, Reader};
use std::collections::{HashMap, HashSet};
use std::fs;
use std::io;
use std::os::unix::fs::MetadataExt;
use std::path::{Path, PathBuf};
use std::time::{SystemTime, UNIX_EPOCH};

pub const VDB: &str = "var/db/pkg";

/// Marks an entry made only so that `pkg_preinst` can run: not installed.
pub const UNFINISHED: &str = ".yoi-unfinished";

/// Files of a vdb entry that yoi reads, and the index field each fills.
const FILES: [(&str, &str); 14] = [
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
    ("REQUIRES", "REQUIRES"),
    ("PROVIDES", "PROVIDES"),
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

/// A disk error leaves bytes that are no text, or zeros.
pub fn is_damaged(text: &str) -> bool {
    text.contains(char::REPLACEMENT_CHARACTER) || text.contains('\0')
}

/// What is no text becomes U+FFFD: one bad file must not block everything.
/// `None`: there is no such file.
fn read_text(path: &Path) -> io::Result<Option<String>> {
    match fs::read(path) {
        Ok(data) => Ok(Some(String::from_utf8(data).unwrap_or_else(|e| String::from_utf8_lossy(e.as_bytes()).into_owned()))),
        Err(e) if e.kind() == io::ErrorKind::NotFound => Ok(None),
        Err(e) => Err(io::Error::new(e.kind(), format!("{}: {e}", path.display()))),
    }
}

impl Installed {
    /// Whether what yoi knows of it (its dependencies...) cannot be believed.
    pub fn is_damaged(&self) -> bool {
        FILES.iter().any(|(_, key)| is_damaged(&self.pkg.field(key)))
    }

    /// Whether its list of files has a line that is none.
    pub fn contents_damaged(&self) -> io::Result<bool> {
        let text = read_text(&self.dir.join("CONTENTS"))?.unwrap_or_default();
        Ok(is_damaged(&text) || text.lines().any(|l| Entry::parse(l).is_none()))
    }

    pub fn contents(&self) -> io::Result<Vec<Entry>> {
        let text = read_text(&self.dir.join("CONTENTS"))?.unwrap_or_default();
        Ok(text.lines().filter_map(Entry::parse).collect())
    }

    /// Gives `each` the paths of [`Installed::contents`], and whether each is a
    /// directory: all, or those with one of these names, in any directory.
    pub fn paths(&self, names: Option<&HashSet<&str>>, mut each: impl FnMut(bool, &str)) -> io::Result<()> {
        let text = read_text(&self.dir.join("CONTENTS"))?.unwrap_or_default();
        // Quicker than line by line, for a few names.
        if names.is_some_and(|n| n.len() < 4 && !n.iter().any(|n| text.contains(n))) {
            return Ok(());
        }
        for (dir, path) in text.lines().filter_map(path_of) {
            if names.is_none_or(|n| n.contains(path.rsplit('/').next().unwrap_or(path))) {
                each(dir, path);
            }
        }
        Ok(())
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

/// The path in a line that [`Entry::parse`] takes, and whether it is a directory.
fn path_of(line: &str) -> Option<(bool, &str)> {
    let (kind, rest) = line.split_once(' ')?;
    match kind {
        "dir" => Some((true, rest)),
        "obj" => Some((false, rest.rsplitn(3, ' ').nth(2)?)),
        "sym" => Some((false, rest.rsplit_once(' ')?.0.split_once(" -> ")?.0)),
        _ => None,
    }
}

/// Runs `f` on parts of `all`, one for each processor, and returns the
/// results in order.
pub fn in_parallel<T: Sync, R: Send>(all: &[T], f: impl Fn(&[T]) -> R + Sync) -> Vec<R> {
    let threads = std::thread::available_parallelism().map_or(1, |n| n.get());
    if threads == 1 || all.len() < 16 {
        return vec![f(all)];
    }
    std::thread::scope(|s| {
        let parts: Vec<_> = all.chunks(all.len().div_ceil(threads).max(1)).map(|c| s.spawn(|| f(c))).collect();
        parts.into_iter().map(|p| p.join().unwrap_or_else(|e| std::panic::resume_unwind(e))).collect()
    })
}

/// What `read_all` found the last time.
const CACHE: &str = "var/cache/yoi/installed.bin";
const CACHE_MAGIC: &str = "yoi installed 2";

/// Reads every installed package under `root`. One whose directory did not
/// change since the last time comes from the cache; as Portage's own cache, it
/// relies on files there being replaced, never written into.
pub fn read_all(root: &Path) -> io::Result<Vec<Installed>> {
    let names = names(root)?;
    let data = fs::read(root.join(CACHE)).unwrap_or_default();
    let known = read_cache(&data).unwrap_or_default();
    let now = SystemTime::now().duration_since(UNIX_EPOCH).map_or(0, |d| d.as_secs() as i64);
    let parts = in_parallel(&names, |names| {
        let read = |cpv: &String| {
            let dir = root.join(VDB).join(cpv);
            let meta = fs::metadata(&dir)?;
            let stamp = format!("{} {}.{}", meta.ino(), meta.ctime(), meta.ctime_nsec());
            let hit = known.get(cpv.as_str()).filter(|(s, _)| *s == stamp);
            let mut pkg = Pkg::default();
            match hit {
                Some((_, values)) => {
                    pkg.set("CPV", cpv);
                    FILES.iter().zip(values).for_each(|((_, key), v)| pkg.set(key, v));
                }
                None => pkg = read_entry(&dir, cpv, &FILES)?,
            }
            // Changed just now: a change after this one may have the same time.
            let keep = hit.is_none() && now - meta.ctime() > 2;
            Ok((Installed { pkg, dir }, stamp, keep))
        };
        names.iter().map(read).collect::<io::Result<Vec<_>>>()
    });
    let all: Vec<_> = parts.into_iter().collect::<io::Result<Vec<_>>>()?.into_iter().flatten().collect();
    if all.iter().any(|(_, _, keep)| *keep) {
        let mut buf = Vec::new();
        put_str(&mut buf, CACHE_MAGIC);
        for (i, stamp, keep) in &all {
            if *keep || known.get(i.pkg.cpv.as_str()).is_some_and(|(s, _)| s == stamp) {
                put_str(&mut buf, &i.pkg.cpv);
                put_str(&mut buf, stamp);
                FILES.iter().for_each(|(_, key)| put_str(&mut buf, &i.pkg.field(key)));
            }
        }
        // Only root can; without it the packages are read again.
        let tmp = root.join(format!("{CACHE}.{}", std::process::id()));
        if fs::write(&tmp, buf).and_then(|_| fs::rename(&tmp, root.join(CACHE))).is_err() {
            let _ = fs::remove_file(&tmp);
        }
    }
    Ok(all.into_iter().map(|(i, _, _)| i).collect())
}

/// Stamp and fields of each package in the cache; `None`: it is damaged.
fn read_cache(data: &[u8]) -> Option<HashMap<&str, (&str, Vec<&str>)>> {
    let mut r = Reader { data, pos: 0 };
    if r.str()? != CACHE_MAGIC {
        return None;
    }
    let mut out = HashMap::new();
    while r.pos < data.len() {
        let (cpv, stamp) = (r.str()?, r.str()?);
        out.insert(cpv, (stamp, FILES.iter().map(|_| r.str()).collect::<Option<_>>()?));
    }
    Some(out)
}

/// Reads these installed packages: of what is known of them only `files`.
pub fn read(root: &Path, names: &[String], files: &[(&str, &str)]) -> io::Result<Vec<Installed>> {
    let parts = in_parallel(names, |names| {
        let read = |cpv: &String| {
            let dir = root.join(VDB).join(cpv);
            Ok(Installed { pkg: read_entry(&dir, cpv, files)?, dir })
        };
        names.iter().map(read).collect::<io::Result<Vec<_>>>()
    });
    Ok(parts.into_iter().collect::<io::Result<Vec<_>>>()?.into_iter().flatten().collect())
}

/// Every installed package's category/name-version, sorted.
pub fn names(root: &Path) -> io::Result<Vec<String>> {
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
            let cpv = format!("{cat_name}/{pf_name}");
            if crate::version::Cpv::parse(&cpv).is_some() && !pf.path().join(UNFINISHED).exists() {
                out.push(cpv);
            }
        }
    }
    out.sort();
    Ok(out)
}

fn read_entry(dir: &Path, cpv: &str, files: &[(&str, &str)]) -> io::Result<Pkg> {
    let mut p = Pkg::default();
    p.set("CPV", cpv);
    for (file, key) in files {
        if let Some(v) = read_text(&dir.join(file))? {
            // `set` makes a space of a control character.
            p.set(key, &v.trim_end().replace('\0', "\u{FFFD}"));
        }
    }
    Ok(p)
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
        // The quick reading finds the same paths, and refuses the same lines.
        for line in ["dir /a b", "obj /a b x 1", "obj /a 1", "obj a", "sym /a -> b -> c 1", "sym /a b 1", "sym /a -> b", "fif /a", "", "dir"] {
            let all = Entry::parse(line).map(|e| (matches!(e, Entry::Dir(_)), e.path().to_string()));
            assert_eq!(path_of(line).map(|(d, p)| (d, p.to_string())), all, "{line:?}");
        }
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

    #[test]
    fn the_cache_follows_the_packages() {
        let root = std::env::temp_dir().join(format!("yoi2-vdbcache-{}", std::process::id()));
        let entry = |pf: &str, slot: &str| {
            let d = root.join(VDB).join("dev-libs").join(pf);
            fs::create_dir_all(&d).unwrap();
            // As Portage changes a file: a new one takes its name.
            fs::write(d.join("new"), slot).and_then(|_| fs::rename(d.join("new"), d.join("SLOT"))).unwrap();
            d
        };
        let slots = || read_all(&root).unwrap().into_iter().map(|i| i.pkg.slot).collect::<Vec<_>>();
        fs::create_dir_all(root.join("var/cache/yoi")).unwrap();
        let (a, _) = (entry("a-1", "0"), entry("b-1", "0"));
        assert_eq!(slots(), ["0", "0"]);
        assert!(!root.join(CACHE).exists(), "too young to be kept");
        std::thread::sleep(std::time::Duration::from_secs(4));
        assert_eq!(slots(), ["0", "0"]);
        // Not how files change there: shows that the cache is used.
        fs::write(a.join("SLOT"), "9").unwrap();
        assert_eq!(slots(), ["0", "0"]);
        entry("a-1", "1");
        entry("c-1", "3");
        assert_eq!(slots(), ["1", "0", "3"]);
        fs::remove_dir_all(a).unwrap();
        assert_eq!(slots(), ["0", "3"]);
        let whole = fs::read(root.join(CACHE)).unwrap();
        for bad in [&b""[..], b"garbage", &whole[..whole.len() - 1]] {
            fs::write(root.join(CACHE), bad).unwrap();
            assert_eq!(slots(), ["0", "3"]);
        }
        fs::remove_dir_all(root).unwrap();
    }
}
