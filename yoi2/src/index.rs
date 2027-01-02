// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! The binhost index: Portage's `Packages` file (architecture C50, C54)
//! and yoi's own copy of it, of which a command reads only what it needs.

use crate::version::Cpv;
use std::collections::HashSet;
use std::fs::File;
use std::io::{self, Read, Write};
use std::ops::Range;
use std::os::unix::fs::FileExt;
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
    /// The libraries it links to, and those it brings.
    pub requires: String,
    pub provides: String,
    /// Binhost URI the package comes from (set by `yoi refresh`, not in Packages).
    pub base: String,
    parsed: OnceLock<Cpv>,
    /// The words of `use_flags`, and of `iuse` without their signs.
    flags: OnceLock<(HashSet<String>, HashSet<String>)>,
}

const FIELDS: [&str; 22] = [
    "CPV", "SLOT", "BUILD_ID", "BUILD_TIME", "PATH", "SIZE", "SHA512", "BLAKE2B", "SHA1", "MD5", "DESC",
    "RDEPEND", "PDEPEND", "IDEPEND", "USE", "IUSE", "LICENSE", "REPO", "DEFINED_PHASES", "YOI_BASE",
    "REQUIRES", "PROVIDES",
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
            "REQUIRES" => &mut self.requires,
            "PROVIDES" => &mut self.provides,
            "YOI_BASE" => &mut self.base,
            _ => return None,
        })
    }

    pub(crate) fn field(&self, key: &str) -> std::borrow::Cow<'_, str> {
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
            "REQUIRES" => &self.requires,
            "PROVIDES" => &self.provides,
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
            let plain = !value.bytes().any(|b| b < b' ' || b == 0x7f || b == 0xc2); // 0xc2: may start one
            *f = if plain { value.to_string() } else { value.replace(char::is_control, " ") };
        }
    }

    pub fn cpv(&self) -> &Cpv {
        self.parsed.get_or_init(|| {
            Cpv::parse(&self.cpv).unwrap_or_else(|| Cpv {
                category: "invalid".into(),
                name: self.cpv.clone(),
                version: crate::version::Version::parse("0").unwrap(),
            })
        })
    }

    fn flags(&self) -> &(HashSet<String>, HashSet<String>) {
        self.flags.get_or_init(|| {
            let iuse = self.iuse.split_whitespace().map(|f| f.trim_start_matches(['+', '-']).to_string());
            (self.use_flags.split_whitespace().map(str::to_string).collect(), iuse.collect())
        })
    }

    pub fn use_set(&self) -> &HashSet<String> {
        &self.flags().0
    }

    pub fn iuse_set(&self) -> &HashSet<String> {
        &self.flags().1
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

    /// Whether an update takes this package in place of `old`: not a later
    /// build of the same version that has the same options, dependencies and
    /// libraries (C92). What a changed library needs is `newer_than`.
    pub fn updates(&self, old: &Pkg) -> bool {
        let same = |a: &str, b: &str| a.split_whitespace().eq(b.split_whitespace());
        self.newer_than(old)
            && !(self.cpv().version == old.cpv().version
                && (self.slot_name(), self.subslot()) == (old.slot_name(), old.subslot())
                && self.use_set() == old.use_set()
                && same(&self.rdepend, &old.rdepend)
                && same(&self.pdepend, &old.pdepend)
                && same(&self.idepend, &old.idepend)
                && same(&self.requires, &old.requires)
                && same(&self.provides, &old.provides))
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

/// The packages of an index, by position.
#[derive(Debug, Default)]
pub struct Pkgs {
    cells: Vec<OnceLock<Box<Pkg>>>,
    /// The cache they are read from when they are asked for, and where each
    /// one starts in it; the last number is the end of the file.
    file: Option<(File, Vec<u32>)>,
}

impl Pkgs {
    pub fn len(&self) -> usize {
        self.cells.len()
    }

    pub fn is_empty(&self) -> bool {
        self.cells.is_empty()
    }

    fn load(&self, i: usize) -> Option<Pkg> {
        let (file, at) = self.file.as_ref()?;
        let mut data = vec![0; at[i + 1].checked_sub(at[i])? as usize];
        file.read_exact_at(&mut data, at[i].into()).ok()?;
        let mut r = Reader { data: &data, pos: 0 };
        let mut p = Pkg::default();
        for f in FIELDS {
            p.set(f, r.str()?);
        }
        Some(p)
    }
}

impl std::ops::Index<usize> for Pkgs {
    type Output = Pkg;

    fn index(&self, i: usize) -> &Pkg {
        self.cells[i].get_or_init(|| Box::new(self.load(i).expect("the package list is damaged: run `sudo yoi refresh`")))
    }
}

/// All packages of the binhosts, sorted by `category/name`, the best version
/// of each first.
#[derive(Debug, Default)]
pub struct Index {
    pub header: Vec<(String, String)>,
    pub pkgs: Pkgs,
    /// Every `category/name`, one on a line, and where each line starts.
    names: String,
    name_at: Vec<u32>,
    /// Position in `pkgs` of the first version of each name; then their number.
    first: Vec<u32>,
    /// Description of the best version of each name, in lower case, for `search`.
    descs: OnceLock<String>,
}

impl Index {
    /// Parses Portage's `Packages` text.
    pub fn parse_packages(text: &str) -> Result<Index, String> {
        let mut lines = text.lines();
        let mut header = Vec::new();
        for line in lines.by_ref().take_while(|l| !l.is_empty()) {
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
        while let Some(start) = lines.find(|l| !l.trim().is_empty()) {
            let mut p = Pkg { repo: inherited_repo.clone(), ..Pkg::default() };
            for line in std::iter::once(start).chain(lines.by_ref().take_while(|l| !l.is_empty())) {
                if let Some((k, v)) = line.split_once(':') {
                    p.set(k, v.trim_start());
                }
            }
            if p.cpv.is_empty() {
                return Err(format!("index entry without CPV: {}", start.escape_debug()));
            }
            let cpv = Cpv::parse(&p.cpv).ok_or_else(|| format!("invalid CPV '{}' in the index", p.cpv))?;
            p.parsed = OnceLock::from(cpv);
            // It becomes a file name of the cache.
            if p.path.starts_with('/') || p.path.split('/').any(|c| c == "..") {
                return Err(format!("{}: unsafe path '{}' in the index", p.cpv, p.path));
            }
            pkgs.push(p);
        }
        Ok(Index::from_parts(header, pkgs))
    }

    pub fn from_parts(header: Vec<(String, String)>, mut pkgs: Vec<Pkg>) -> Index {
        // Best first: highest version, then last build.
        pkgs.sort_by(|a, b| {
            let (ca, cb) = (a.cpv(), b.cpv());
            (&ca.category, &ca.name).cmp(&(&cb.category, &cb.name)).then_with(|| cb.version.cmp(&ca.version)).then_with(|| b.cmp_build(a))
        });
        let (mut names, mut first) = (String::new(), Vec::new());
        let mut last = "";
        for (i, p) in pkgs.iter().enumerate() {
            let cp = &p.cpv[..p.cpv().category.len() + 1 + p.cpv().name.len()];
            if cp != last {
                names.extend([cp, "\n"]);
                first.push(i as u32);
                last = cp;
            }
        }
        first.push(pkgs.len() as u32);
        let pkgs = Pkgs { cells: pkgs.into_iter().map(|p| OnceLock::from(Box::new(p))).collect(), file: None };
        Index { header, pkgs, name_at: starts(&names), names, first, descs: OnceLock::new() }
    }

    /// The packages, each with the binhost it comes from.
    pub fn into_pkgs(self, base: &str) -> impl Iterator<Item = Pkg> {
        self.pkgs.cells.into_iter().filter_map(OnceLock::into_inner).map(move |p| Pkg { base: base.to_string(), ..*p })
    }

    pub fn header(&self, key: &str) -> Option<&str> {
        self.header.iter().find(|(k, _)| k == key).map(|(_, v)| v.as_str())
    }

    /// Versions of `category/name`, best first.
    pub fn versions(&self, cp: &str) -> impl Iterator<Item = &Pkg> {
        self.version_ids(cp).map(|i| &self.pkgs[i])
    }

    /// Positions in `pkgs` of the versions of `category/name`, best first.
    pub fn version_ids(&self, cp: &str) -> Range<usize> {
        self.find(cp).map_or(0..0, |k| self.first[k] as usize..self.first[k + 1] as usize)
    }

    pub fn contains_cp(&self, cp: &str) -> bool {
        self.find(cp).is_some()
    }

    fn find(&self, cp: &str) -> Option<usize> {
        let name = |at: u32| self.names[at as usize..].split('\n').next().unwrap_or("");
        self.name_at.binary_search_by(|&at| order(name(at)).cmp(&order(cp))).ok()
    }

    /// Names whose `name` part (without category) is `name`.
    pub fn cps_named(&self, name: &str) -> Vec<&str> {
        // One search in the whole text is quicker than one for each line.
        let ends = self.names.match_indices(&format!("/{name}\n")).map(|(i, m)| i + m.len() - 1).collect::<Vec<_>>();
        let line = |end: usize| &self.names[self.names[..end].rfind('\n').map_or(0, |i| i + 1)..end];
        ends.into_iter().map(line).filter(|_| !name.contains(['/', '\n'])).collect()
    }

    /// Names close to `name`, for a mistyped word; closest first, three at most:
    /// programs, or else the rest.
    pub fn near(&self, name: &str) -> Vec<String> {
        let names = |keep: fn(&str) -> bool| {
            nearest(name, self.names.lines().filter(|cp| keep(cp)).filter_map(|cp| cp.rsplit('/').next()))
        };
        let programs = names(|cp| !side(cp));
        if programs.is_empty() { names(side) } else { programs }
    }

    /// Packages whose name or description contains every term (any case),
    /// one entry per `category/name`, best version: the packages with that
    /// name first, then those with the words in their name.
    pub fn search(&self, terms: &[String]) -> Vec<&Pkg> {
        let terms: Vec<String> = terms.iter().map(|t| t.to_lowercase()).collect();
        let mut out: Vec<&Pkg> = self
            .names
            .lines()
            .zip(self.descs().lines())
            .enumerate()
            .filter(|(_, (cp, desc))| {
                let cp = cp.to_lowercase();
                terms.iter().all(|t| cp.contains(t.as_str()) || desc.contains(t.as_str()))
            })
            .map(|(k, _)| &self.pkgs[self.first[k] as usize])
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

    fn descs(&self) -> &str {
        self.descs.get_or_init(|| {
            let best = self.first.iter().take(self.name_at.len());
            best.flat_map(|&i| [self.pkgs[i as usize].desc.to_lowercase(), "\n".into()]).collect()
        })
    }

    // The cache: magic, length of the two parts that follow; what every
    // command needs (header, names, `first`, where each package starts); the
    // descriptions; then each package's fields as length-prefixed strings, in
    // the order of FIELDS.
    const MAGIC: &'static [u8; 8] = b"YOI2IX05";

    pub fn write_cache(&self, path: &Path) -> io::Result<()> {
        let mut bodies = Vec::with_capacity(self.pkgs.len() * 700);
        let mut at = Vec::with_capacity(self.pkgs.len() + 1);
        for i in 0..self.pkgs.len() {
            at.push(bodies.len() as u32);
            for f in FIELDS {
                put_str(&mut bodies, &self.pkgs[i].field(f));
            }
        }
        at.push(bodies.len() as u32);
        let mut front = Vec::new();
        put_u32(&mut front, self.header.len() as u32);
        for (k, v) in &self.header {
            put_str(&mut front, k);
            put_str(&mut front, v);
        }
        put_str(&mut front, &self.names);
        for list in [&self.first, &at] {
            put_u32(&mut front, list.len() as u32);
            list.iter().for_each(|&n| put_u32(&mut front, n));
        }
        let mut head = Self::MAGIC.to_vec();
        put_u32(&mut head, front.len() as u32);
        put_u32(&mut head, self.descs().len() as u32);
        let tmp = path.with_extension("tmp");
        let write = || {
            let mut f = File::create(&tmp)?;
            for part in [&head, &front, self.descs().as_bytes(), &bodies] {
                f.write_all(part)?;
            }
            f.sync_all()?;
            std::fs::rename(&tmp, path)
        };
        write().inspect_err(|_| {
            let _ = std::fs::remove_file(&tmp); // the disk may be full
        })
    }

    /// `descs`: whether `search` will be used.
    pub fn read_cache(path: &Path, descs: bool) -> io::Result<Index> {
        let mut file = File::open(path)?;
        let size = file.metadata()?.len();
        let mut read = || -> Option<Index> {
            let mut head = [0; 16];
            file.read_exact(&mut head).ok()?;
            let mut r = Reader { data: head.strip_prefix(Self::MAGIC)?, pos: 0 };
            let (front, words) = (r.u32()? as usize, r.u32()? as usize);
            let start = (head.len() + front + words) as u64;
            if start > size {
                return None;
            }
            let mut data = vec![0; front + if descs { words } else { 0 }];
            file.read_exact(&mut data).ok()?;
            let mut r = Reader { data: &data, pos: 0 };
            let header = (0..r.u32()?).map(|_| Some((r.string()?, r.string()?))).collect::<Option<_>>()?;
            let names = r.string()?;
            let first = r.numbers()?;
            let mut at = r.numbers()?;
            at.iter_mut().for_each(|n| *n = n.saturating_add(start as u32));
            let name_at = starts(&names);
            let good = first.len() == name_at.len() + 1 && first.is_sorted() && first.last().map(|&n| n as usize + 1) == Some(at.len())
                && at.last().map(|&n| n.into()) == Some(size);
            let known = OnceLock::new();
            if descs {
                let _ = known.set(String::from_utf8(data.split_off(front)).ok()?);
            }
            let pkgs = Pkgs { cells: (1..at.len()).map(|_| OnceLock::new()).collect(), file: Some((file.try_clone().ok()?, at)) };
            good.then_some(Index { header, pkgs, names, name_at, first, descs: known })
        };
        read().ok_or_else(|| io::Error::new(io::ErrorKind::InvalidData, "damaged index cache"))
    }
}

/// Where each line of `text` starts.
fn starts(text: &str) -> Vec<u32> {
    let ends = text.bytes().enumerate().filter(|(_, b)| *b == b'\n').map(|(i, _)| i as u32 + 1);
    let mut at: Vec<u32> = std::iter::once(0).chain(ends).collect();
    at.pop();
    at
}

/// The order of names in the index: by category, then by name.
fn order(cp: &str) -> (&str, &str) {
    cp.split_once('/').unwrap_or((cp, ""))
}

/// Libraries, modules, accounts and documentation, not programs.
pub fn side(cp: &str) -> bool {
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

/// The words of `list` that look like `word`: first those that start with
/// `word-` (-bin before the others), then a letter or two away, or starting with it.
pub fn nearest<'a>(word: &str, list: impl Iterator<Item = &'a str>) -> Vec<String> {
    let word = word.to_lowercase();
    let far = word.chars().count().div_ceil(4).min(2);
    let mut found: Vec<(usize, usize, &str)> = list
        .filter_map(|w| {
            if let Some(rest) = w.strip_prefix(word.as_str()).filter(|r| r.starts_with('-') && word.len() > 1) {
                return Some((usize::from(rest != "-bin"), w.len(), w));
            }
            let d = distance(&word, &w.to_lowercase());
            if d <= far {
                Some((1 + d, 0, w))
            } else {
                (word.len() > 2 && w.starts_with(&word)).then(|| (1 + far + w.len() - word.len(), 0, w))
            }
        })
        .collect();
    found.sort();
    found.dedup();
    found.into_iter().take(3).map(|(.., w)| w.to_string()).collect()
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

pub(crate) fn put_str(buf: &mut Vec<u8>, s: &str) {
    put_u32(buf, s.len() as u32);
    buf.extend_from_slice(s.as_bytes());
}

pub(crate) struct Reader<'a> {
    pub data: &'a [u8],
    pub pos: usize,
}

impl<'a> Reader<'a> {
    fn u32(&mut self) -> Option<u32> {
        let b = self.data.get(self.pos..self.pos + 4)?;
        self.pos += 4;
        Some(u32::from_le_bytes(b.try_into().ok()?))
    }

    pub fn str(&mut self) -> Option<&'a str> {
        let n = self.u32()? as usize;
        let b = self.data.get(self.pos..self.pos + n)?;
        self.pos += n;
        std::str::from_utf8(b).ok()
    }

    fn string(&mut self) -> Option<String> {
        self.str().map(str::to_string)
    }

    fn numbers(&mut self) -> Option<Vec<u32>> {
        let n = self.u32()? as usize;
        let b = self.data.get(self.pos..self.pos.checked_add(n.checked_mul(4)?)?)?;
        self.pos += 4 * n;
        Some(b.chunks_exact(4).map(|b| u32::from_le_bytes(b.try_into().unwrap())).collect())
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
        let names = ["ruff", "rst", "rush", "rust-vim-tool", "rust-bin", "rustup"];
        assert_eq!(nearest("rust", names.into_iter()), ["rust-bin", "rust-vim-tool", "rst"]);
    }

    #[test]
    fn binary_cache_round_trip() {
        let idx = Index::parse_packages(INDEX).unwrap();
        let dir = std::env::temp_dir().join(format!("yoi2-cache-{}", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        let path = dir.join("index.bin");
        idx.write_cache(&path).unwrap();
        let back = Index::read_cache(&path, false).unwrap();
        assert_eq!(back.pkgs.len(), 3);
        assert_eq!(back.header("REPO"), Some("yoicore"));
        let foo = back.versions("dev-libs/foo").next().unwrap();
        assert_eq!((foo.path.as_str(), foo.size), ("dev-libs__foo__foo-1.1-2.gpkg.tar", 21));
        assert_eq!(back.cps_named("bar"), ["dev-libs/bar"]);
        assert!(back.contains_cp("dev-libs/bar") && !back.contains_cp("dev-libs/ba") && back.versions("dev-libs/baz").next().is_none());
        for descs in [true, false] {
            let hits = Index::read_cache(&path, descs).unwrap();
            assert_eq!(hits.search(&["TOOLS".into()])[0].cpv, "dev-libs/bar-2");
        }
        let whole = std::fs::read(&path).unwrap();
        for bad in [&b"garbage"[..], b"", &whole[..12], &whole[..60], &whole[..whole.len() - 1]] {
            std::fs::write(&path, bad).unwrap();
            assert!(Index::read_cache(&path, true).is_err() && Index::read_cache(&path, false).is_err());
        }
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
