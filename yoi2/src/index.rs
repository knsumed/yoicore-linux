// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! The binhost index: Portage's `Packages` file (architecture C50, C54)
//! and yoi's compact binary copy of it, read on every command.

use crate::version::Cpv;
use std::collections::{HashMap, HashSet};
use std::io::{self, Read, Write};
use std::path::Path;
use std::sync::OnceLock;

/// One binary package of the index, or one installed package.
#[derive(Clone, Debug, Default)]
pub struct Pkg {
    pub cpv: String,
    pub slot: String,
    pub build_id: String,
    pub build_time: u64,
    pub path: String,
    pub size: u64,
    pub sha512: String,
    pub blake2b: String,
    pub sha1: String,
    pub md5: String,
    pub desc: String,
    pub rdepend: String,
    pub pdepend: String,
    pub idepend: String,
    pub use_flags: String,
    pub iuse: String,
    pub license: String,
    pub repo: String,
    pub defined_phases: String,
    /// Binhost URI the package comes from (set by `yoi refresh`, not in Packages).
    pub base: String,
    parsed: OnceLock<Parsed>,
}

#[derive(Clone, Debug)]
struct Parsed {
    cpv: Cpv,
    use_set: HashSet<String>,
    iuse_set: HashSet<String>,
}

const FIELDS: [&str; 20] = [
    "CPV", "SLOT", "BUILD_ID", "BUILD_TIME", "PATH", "SIZE", "SHA512", "BLAKE2B", "SHA1", "MD5", "DESC",
    "RDEPEND", "PDEPEND", "IDEPEND", "USE", "IUSE", "LICENSE", "REPO", "DEFINED_PHASES", "YOI_BASE",
];

impl Pkg {
    fn field_mut(&mut self, key: &str) -> Option<&mut String> {
        Some(match key {
            "CPV" => &mut self.cpv,
            "SLOT" => &mut self.slot,
            "BUILD_ID" => &mut self.build_id,
            "PATH" => &mut self.path,
            "SHA512" => &mut self.sha512,
            "BLAKE2B" => &mut self.blake2b,
            "SHA1" => &mut self.sha1,
            "MD5" => &mut self.md5,
            "DESC" | "DESCRIPTION" => &mut self.desc,
            "RDEPEND" => &mut self.rdepend,
            "PDEPEND" => &mut self.pdepend,
            "IDEPEND" => &mut self.idepend,
            "USE" => &mut self.use_flags,
            "IUSE" => &mut self.iuse,
            "LICENSE" => &mut self.license,
            "REPO" | "repository" => &mut self.repo,
            "DEFINED_PHASES" => &mut self.defined_phases,
            "YOI_BASE" => &mut self.base,
            _ => return None,
        })
    }

    fn field(&self, key: &str) -> std::borrow::Cow<'_, str> {
        let v: &str = match key {
            "SIZE" => return self.size.to_string().into(),
            "BUILD_TIME" => return self.build_time.to_string().into(),
            "CPV" => &self.cpv,
            "SLOT" => &self.slot,
            "BUILD_ID" => &self.build_id,
            "PATH" => &self.path,
            "SHA512" => &self.sha512,
            "BLAKE2B" => &self.blake2b,
            "SHA1" => &self.sha1,
            "MD5" => &self.md5,
            "DESC" => &self.desc,
            "RDEPEND" => &self.rdepend,
            "PDEPEND" => &self.pdepend,
            "IDEPEND" => &self.idepend,
            "USE" => &self.use_flags,
            "IUSE" => &self.iuse,
            "LICENSE" => &self.license,
            "REPO" => &self.repo,
            "DEFINED_PHASES" => &self.defined_phases,
            "YOI_BASE" => &self.base,
            _ => "",
        };
        v.into()
    }

    pub fn set(&mut self, key: &str, value: &str) {
        if key == "SIZE" {
            self.size = value.trim().parse().unwrap_or(0);
        } else if key == "BUILD_TIME" {
            self.build_time = value.trim().parse().unwrap_or(0);
        } else if let Some(f) = self.field_mut(key) {
            // The list may be unsigned: no control character of it may reach
            // the terminal (`search`, `info`, error messages).
            *f = value.replace(char::is_control, " ");
        }
    }

    fn parsed(&self) -> &Parsed {
        self.parsed.get_or_init(|| Parsed {
            cpv: Cpv::parse(&self.cpv).unwrap_or_else(|| Cpv {
                category: "invalid".into(),
                name: self.cpv.clone(),
                version: crate::version::Version::parse("0").unwrap(),
            }),
            use_set: self.use_flags.split_whitespace().map(str::to_string).collect(),
            iuse_set: self
                .iuse
                .split_whitespace()
                .map(|f| f.trim_start_matches(['+', '-']).to_string())
                .collect(),
        })
    }

    pub fn cpv(&self) -> &Cpv {
        &self.parsed().cpv
    }

    pub fn use_set(&self) -> &HashSet<String> {
        &self.parsed().use_set
    }

    pub fn iuse_set(&self) -> &HashSet<String> {
        &self.parsed().iuse_set
    }

    /// The slot without its sub-slot, "0" when unset.
    pub fn slot_name(&self) -> &str {
        let s = self.slot.split('/').next().unwrap_or("");
        if s.is_empty() { "0" } else { s }
    }

    pub fn subslot(&self) -> &str {
        self.slot.split_once('/').map(|(_, b)| b).unwrap_or_else(|| self.slot_name())
    }

    pub fn build_id_num(&self) -> u64 {
        self.build_id.parse().unwrap_or(0)
    }

    /// Whether this package replaces `old`, the same package in the same
    /// slot: a higher version, or a later build of the same one. As Portage
    /// (--rebuilt-binaries) by date: every builder counts its own BUILD_ID.
    pub fn newer_than(&self, old: &Pkg) -> bool {
        self.cpv().version.cmp(&old.cpv().version).then_with(|| self.cmp_build(old)).is_gt()
    }

    fn cmp_build(&self, other: &Pkg) -> std::cmp::Ordering {
        if self.build_time == 0 || other.build_time == 0 {
            return self.build_id_num().cmp(&other.build_id_num());
        }
        self.build_time.cmp(&other.build_time)
    }

    pub fn candidate(&self) -> crate::atom::Candidate<'_> {
        let c = self.cpv();
        crate::atom::Candidate {
            category: &c.category,
            name: &c.name,
            version: &c.version,
            slot: self.slot_name(),
            subslot: self.subslot(),
            repo: &self.repo,
            use_flags: self.use_set(),
            iuse: self.iuse_set(),
        }
    }
}

/// All packages of one binhost, indexed by `category/name`.
#[derive(Debug, Default)]
pub struct Index {
    pub header: Vec<(String, String)>,
    pub pkgs: Vec<Pkg>,
    by_cp: HashMap<String, Vec<usize>>,
}

impl Index {
    /// Parses Portage's `Packages` text.
    pub fn parse_packages(text: &str) -> Result<Index, String> {
        let mut blocks = text.split("\n\n");
        let mut header = Vec::new();
        for line in blocks.next().unwrap_or("").lines() {
            if let Some((k, v)) = line.split_once(':') {
                header.push((k.to_string(), v.trim_start().to_string()));
            }
        }
        let inherited_repo = header
            .iter()
            .find(|(k, _)| k == "REPO" || k == "repository")
            .map(|(_, v)| v.clone())
            .unwrap_or_default();
        let mut pkgs = Vec::new();
        for block in blocks {
            if block.trim().is_empty() {
                continue;
            }
            let mut p = Pkg { repo: inherited_repo.clone(), ..Pkg::default() };
            for line in block.lines() {
                if let Some((k, v)) = line.split_once(':') {
                    p.set(k, v.trim_start());
                }
            }
            if p.cpv.is_empty() {
                return Err(format!("index entry without CPV: {}", block.escape_debug()));
            }
            if Cpv::parse(&p.cpv).is_none() {
                return Err(format!("invalid CPV '{}' in the index", p.cpv));
            }
            // It becomes a file name of the cache.
            if p.path.starts_with('/') || p.path.split('/').any(|c| c == "..") {
                return Err(format!("{}: unsafe path '{}' in the index", p.cpv, p.path));
            }
            pkgs.push(p);
        }
        Ok(Index::from_parts(header, pkgs))
    }

    pub fn from_parts(header: Vec<(String, String)>, pkgs: Vec<Pkg>) -> Index {
        let mut by_cp: HashMap<String, Vec<usize>> = HashMap::new();
        for (i, p) in pkgs.iter().enumerate() {
            by_cp.entry(cp_of(&p.cpv).to_string()).or_default().push(i);
        }
        for list in by_cp.values_mut() {
            // Best first: highest version, then last build.
            list.sort_by(|&a, &b| {
                let (pa, pb) = (&pkgs[a], &pkgs[b]);
                pb.cpv()
                    .version
                    .cmp(&pa.cpv().version)
                    .then_with(|| pb.cmp_build(pa))
            });
        }
        Index { header, pkgs, by_cp }
    }

    pub fn header(&self, key: &str) -> Option<&str> {
        self.header.iter().find(|(k, _)| k == key).map(|(_, v)| v.as_str())
    }

    /// Versions of `category/name`, best first.
    pub fn versions(&self, cp: &str) -> impl Iterator<Item = &Pkg> {
        self.by_cp.get(cp).into_iter().flatten().map(|&i| &self.pkgs[i])
    }

    /// Positions in `pkgs` of the versions of `category/name`, best first.
    pub fn version_ids(&self, cp: &str) -> &[usize] {
        self.by_cp.get(cp).map(Vec::as_slice).unwrap_or(&[])
    }

    pub fn contains_cp(&self, cp: &str) -> bool {
        self.by_cp.contains_key(cp)
    }

    /// Names whose `name` part (without category) is `name`.
    pub fn cps_named(&self, name: &str) -> Vec<&str> {
        let mut out: Vec<&str> = self
            .by_cp
            .keys()
            .filter(|cp| cp.rsplit('/').next() == Some(name))
            .map(String::as_str)
            .collect();
        out.sort();
        out
    }

    /// Names close to `name`, for a mistyped word; closest first, three at most.
    pub fn near(&self, name: &str) -> Vec<String> {
        nearest(name, self.by_cp.keys().filter_map(|cp| cp.rsplit('/').next()))
    }

    /// Packages whose name or description contains every term (any case),
    /// one entry per `category/name`, best version: the packages with that
    /// name first, then those with the words in their name.
    pub fn search(&self, terms: &[String]) -> Vec<&Pkg> {
        let terms: Vec<String> = terms.iter().map(|t| t.to_lowercase()).collect();
        let mut out: Vec<&Pkg> = self
            .by_cp
            .iter()
            .filter_map(|(cp, list)| {
                let best = &self.pkgs[list[0]];
                let hay_desc = best.desc.to_lowercase();
                let hay_cp = cp.to_lowercase();
                terms
                    .iter()
                    .all(|t| hay_cp.contains(t.as_str()) || hay_desc.contains(t.as_str()))
                    .then_some(best)
            })
            .collect();
        out.sort_by_cached_key(|p| {
            let name = p.cpv().name.to_lowercase();
            let rank = match &terms[..] {
                [t] if *t == name => 0,
                t if t.iter().all(|t| name.contains(t.as_str())) => 1,
                _ => 2,
            };
            (rank, &p.cpv)
        });
        out
    }

    // Compact binary copy: magic, header, then each package's fields as
    // length-prefixed strings, in the order of FIELDS.
    const MAGIC: &'static [u8; 8] = b"YOI2IX03";

    pub fn write_cache(&self, path: &Path) -> io::Result<()> {
        let mut buf = Vec::with_capacity(self.pkgs.len() * 512);
        buf.extend_from_slice(Self::MAGIC);
        put_u32(&mut buf, self.header.len() as u32);
        for (k, v) in &self.header {
            put_str(&mut buf, k);
            put_str(&mut buf, v);
        }
        put_u32(&mut buf, self.pkgs.len() as u32);
        for p in &self.pkgs {
            for f in FIELDS {
                put_str(&mut buf, &p.field(f));
            }
        }
        let tmp = path.with_extension("tmp");
        let write = || {
            let mut f = std::fs::File::create(&tmp)?;
            f.write_all(&buf)?;
            f.sync_all()?;
            std::fs::rename(&tmp, path)
        };
        write().inspect_err(|_| {
            let _ = std::fs::remove_file(&tmp); // the disk may be full
        })
    }

    pub fn read_cache(path: &Path) -> io::Result<Index> {
        let mut data = Vec::new();
        std::fs::File::open(path)?.read_to_end(&mut data)?;
        let bad = || io::Error::new(io::ErrorKind::InvalidData, "damaged index cache");
        if !data.starts_with(Self::MAGIC) {
            return Err(bad());
        }
        let mut r = Reader { data: &data, pos: 8 };
        let n = r.u32().ok_or_else(bad)?;
        let mut header = Vec::new();
        for _ in 0..n {
            header.push((r.string().ok_or_else(bad)?, r.string().ok_or_else(bad)?));
        }
        let n = r.u32().ok_or_else(bad)? as usize;
        let mut pkgs = Vec::with_capacity(n);
        for _ in 0..n {
            let mut p = Pkg::default();
            for f in FIELDS {
                let v = r.str().ok_or_else(bad)?;
                p.set(f, v);
            }
            pkgs.push(p);
        }
        Ok(Index::from_parts(header, pkgs))
    }
}

/// Libraries, modules, accounts and documentation, not programs.
fn side(cp: &str) -> bool {
    let cat = cp.split('/').next().unwrap_or("");
    let programs = ["dev-build", "dev-db", "dev-debug", "dev-lang", "dev-util", "dev-vcs"];
    ["acct-group", "acct-user", "app-alternatives", "app-doc", "app-emacs", "app-vim", "virtual", "x11-plugins"].contains(&cat)
        || cat.ends_with("-libs")
        || cat.starts_with("dev-") && !programs.contains(&cat)
}

/// `docker` means the program, not its Python module or its system user:
/// of several packages with one name, the only one that is not a side
/// package; all of them when that does not decide.
pub fn main_ones(cps: Vec<&str>) -> Vec<&str> {
    let main: Vec<&str> = cps.iter().copied().filter(|cp| !side(cp)).collect();
    if main.len() == 1 { main } else { cps }
}

/// The words of `list` that look like `word`: a letter or two away, or
/// starting with it.
pub fn nearest<'a>(word: &str, list: impl Iterator<Item = &'a str>) -> Vec<String> {
    let word = word.to_lowercase();
    let far = word.chars().count().div_ceil(4).min(2);
    let mut found: Vec<(usize, &str)> = list
        .filter_map(|w| {
            let d = distance(&word, &w.to_lowercase());
            if d <= far {
                Some((d, w))
            } else {
                (word.len() > 2 && w.starts_with(&word)).then(|| (far + w.len() - word.len(), w))
            }
        })
        .collect();
    found.sort();
    found.dedup();
    found.into_iter().take(3).map(|(_, w)| w.to_string()).collect()
}

/// Letters to add, drop, change or swap between `a` and `b`.
fn distance(a: &str, b: &str) -> usize {
    let (a, b): (Vec<char>, Vec<char>) = (a.chars().collect(), b.chars().collect());
    let mut rows = vec![(0..=b.len()).collect::<Vec<usize>>()];
    for i in 1..=a.len() {
        let mut row = vec![i];
        for j in 1..=b.len() {
            let mut d = (rows[i - 1][j] + 1).min(row[j - 1] + 1);
            d = d.min(rows[i - 1][j - 1] + usize::from(a[i - 1] != b[j - 1]));
            if i > 1 && j > 1 && a[i - 1] == b[j - 2] && a[i - 2] == b[j - 1] {
                d = d.min(rows[i - 2][j - 2] + 1);
            }
            row.push(d);
        }
        rows.push(row);
    }
    rows[a.len()][b.len()]
}

pub fn cp_of(cpv: &str) -> &str {
    match cpv.split_once('/') {
        Some((cat, pf)) => match crate::version::split_pf(pf) {
            Some((name, _)) => &cpv[..cat.len() + 1 + name.len()],
            None => cpv,
        },
        None => cpv,
    }
}

fn put_u32(buf: &mut Vec<u8>, n: u32) {
    buf.extend_from_slice(&n.to_le_bytes());
}

fn put_str(buf: &mut Vec<u8>, s: &str) {
    put_u32(buf, s.len() as u32);
    buf.extend_from_slice(s.as_bytes());
}

struct Reader<'a> {
    data: &'a [u8],
    pos: usize,
}

impl<'a> Reader<'a> {
    fn u32(&mut self) -> Option<u32> {
        let b = self.data.get(self.pos..self.pos + 4)?;
        self.pos += 4;
        Some(u32::from_le_bytes(b.try_into().ok()?))
    }

    fn str(&mut self) -> Option<&'a str> {
        let n = self.u32()? as usize;
        let b = self.data.get(self.pos..self.pos + n)?;
        self.pos += n;
        std::str::from_utf8(b).ok()
    }

    fn string(&mut self) -> Option<String> {
        self.str().map(str::to_string)
    }
}

#[cfg(test)]
pub(crate) mod tests {
    use super::*;

    pub const INDEX: &str = "ARCH: amd64
REPO: yoicore
VERSION: 0

BUILD_ID: 1
CPV: dev-libs/foo-1.0
DESC: A foo library
PATH: dev-libs__foo__foo-1.0-1.gpkg.tar
RDEPEND: dev-libs/bar
SHA1: aa
SIZE: 20
SLOT: 0/1
USE: ssl
IUSE: +ssl test

BUILD_ID: 2
CPV: dev-libs/foo-1.1
DESC: A foo library
PATH: dev-libs__foo__foo-1.1-2.gpkg.tar
RDEPEND: dev-libs/bar
SIZE: 21
SLOT: 0/1

CPV: dev-libs/bar-2
DESC: Bar tools
PATH: dev-libs__bar__bar-2-1.gpkg.tar
SIZE: 5
";

    #[test]
    fn parses_packages_and_sorts_versions() {
        let idx = Index::parse_packages(INDEX).unwrap();
        assert_eq!(idx.pkgs.len(), 3);
        assert_eq!(idx.header("ARCH"), Some("amd64"));
        let v: Vec<&str> = idx.versions("dev-libs/foo").map(|p| p.cpv.as_str()).collect();
        assert_eq!(v, ["dev-libs/foo-1.1", "dev-libs/foo-1.0"]);
        let foo = idx.versions("dev-libs/foo").last().unwrap();
        assert_eq!((foo.slot_name(), foo.subslot(), foo.size), ("0", "1", 20));
        assert!(foo.iuse_set().contains("ssl") && foo.use_set().contains("ssl"));
        assert_eq!(foo.repo, "yoicore");
        assert_eq!(idx.cps_named("bar"), ["dev-libs/bar"]);
    }

    #[test]
    fn search_matches_all_terms() {
        let idx = Index::parse_packages(INDEX).unwrap();
        let hits: Vec<&str> =
            idx.search(&["LIB".into(), "foo".into()]).iter().map(|p| p.cpv.as_str()).collect();
        assert_eq!(hits, ["dev-libs/foo-1.1"]);
        assert_eq!(idx.search(&["tools".into()]).len(), 1);
        assert!(idx.search(&["nothing".into()]).is_empty());
    }

    #[test]
    fn the_program_before_its_modules() {
        let docker = vec!["app-containers/docker", "app-emacs/docker", "dev-python/docker"];
        assert_eq!(main_ones(docker), ["app-containers/docker"]);
        let dolphin = vec!["games-emulation/dolphin", "kde-apps/dolphin"];
        assert_eq!(main_ones(dolphin.clone()), dolphin);
        assert_eq!(main_ones(vec!["acct-user/man", "virtual/man"]).len(), 2);
    }

    #[test]
    fn near_names() {
        let names = ["firefox-bin", "vlc", "hyprland", "hypridle", "git", "gitg", "zsh"];
        let near = |w| nearest(w, names.iter().copied());
        assert_eq!(near("hyprlnad"), ["hyprland"]);
        assert_eq!(near("firefox"), ["firefox-bin"]);
        assert_eq!(near("gti"), ["git"]);
        assert!(near("blender").is_empty());
    }

    #[test]
    fn binary_cache_round_trip() {
        let idx = Index::parse_packages(INDEX).unwrap();
        let dir = std::env::temp_dir().join(format!("yoi2-cache-{}", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        let path = dir.join("index.bin");
        idx.write_cache(&path).unwrap();
        let back = Index::read_cache(&path).unwrap();
        assert_eq!(back.pkgs.len(), 3);
        assert_eq!(back.header("REPO"), Some("yoicore"));
        let foo = back.versions("dev-libs/foo").next().unwrap();
        assert_eq!((foo.path.as_str(), foo.size), ("dev-libs__foo__foo-1.1-2.gpkg.tar", 21));
        std::fs::write(&path, b"garbage").unwrap();
        assert!(Index::read_cache(&path).is_err());
        std::fs::remove_dir_all(dir).unwrap();
    }

    #[test]
    fn bad_entries_are_errors() {
        assert!(Index::parse_packages("ARCH: amd64\n\nSIZE: 1\n").is_err());
        assert!(Index::parse_packages("ARCH: amd64\n\nCPV: nonsense\n").is_err());
    }

    #[test]
    fn a_hostile_list_cannot_drive_the_terminal() {
        let idx = Index::parse_packages("A: b\n\nCPV: dev-libs/a-1\nDESC: x\x1b[31m y\u{9b}2K\nLICENSE: \x07\n").unwrap();
        assert_eq!((idx.pkgs[0].desc.as_str(), idx.pkgs[0].license.as_str()), ("x [31m y 2K", " "));
        for block in ["CPV: dev-libs/\x1b[2Ka-1\n", "CPV: ../a-1\n", "CPV: dev-libs/a[-1\n", "DESC: \x1b[2K\n"] {
            let e = Index::parse_packages(&format!("A: b\n\n{block}")).unwrap_err();
            assert!(!e.contains('\x1b'), "{e:?}");
        }
    }

    #[test]
    fn the_later_build_is_newer() {
        let p = |id: &str, time: &str| {
            let mut p = Pkg::default();
            for (k, v) in [("CPV", "a/b-1"), ("BUILD_ID", id), ("BUILD_TIME", time)] {
                p.set(k, v);
            }
            p
        };
        // Two builders, each with its own count.
        assert!(p("2", "200").newer_than(&p("2", "100")) && p("1", "200").newer_than(&p("5", "100")));
        assert!(!p("9", "100").newer_than(&p("1", "100")));
        assert!(p("2", "").newer_than(&p("1", "100")) && !p("1", "").newer_than(&p("1", "100")));
    }

    #[test]
    fn cp_of_strips_version() {
        assert_eq!(cp_of("x11-libs/gtk+-3.24.49-r1"), "x11-libs/gtk+");
    }
}
