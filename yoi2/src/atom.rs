// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! Dependency atoms (PMS 8.3) and dependency strings (PMS 8.2), as the
//! binhost index stores them: already reduced for the package's USE flags.

use crate::version::{split_pf, Version};
use std::collections::HashSet;
use std::fmt;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Op {
    Lt,
    Le,
    Eq,
    EqGlob,
    Tilde,
    Ge,
    Gt,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Blocker {
    None,
    Weak,
    Strong,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum UseKind {
    Enabled,
    Disabled,
    IfEnabled,
    IfDisabled,
    Equal,
    NotEqual,
}

#[derive(Clone, Debug, PartialEq, Eq)]
struct UseDep {
    flag: String,
    kind: UseKind,
    default: Option<bool>,
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Atom {
    pub blocker: Blocker,
    pub op: Option<Op>,
    pub category: String,
    pub name: String,
    pub version: Option<Version>,
    pub slot: Option<String>,
    pub subslot: Option<String>,
    pub repo: Option<String>,
    usedeps: Vec<UseDep>,
    text: String,
}

/// What an atom is matched against: an available or an installed package.
pub struct Candidate<'a> {
    pub category: &'a str,
    pub name: &'a str,
    pub version: &'a Version,
    pub slot: &'a str,
    pub subslot: &'a str,
    pub repo: &'a str,
    pub use_flags: &'a HashSet<String>,
    pub iuse: &'a HashSet<String>,
}

impl Atom {
    pub fn parse(text: &str) -> Result<Atom, String> {
        let bad = |why: &str| format!("invalid atom '{text}': {why}");
        let mut s = text;
        let blocker = if let Some(r) = s.strip_prefix("!!") {
            s = r;
            Blocker::Strong
        } else if let Some(r) = s.strip_prefix('!') {
            s = r;
            Blocker::Weak
        } else {
            Blocker::None
        };
        let op = [
            ("<=", Op::Le),
            (">=", Op::Ge),
            ("<", Op::Lt),
            (">", Op::Gt),
            ("=", Op::Eq),
            ("~", Op::Tilde),
        ]
        .iter()
        .find_map(|(p, op)| s.strip_prefix(p).map(|r| (*op, r)));
        let mut op = op.map(|(op, r)| {
            s = r;
            op
        });
        let mut usedeps = Vec::new();
        if let Some(i) = s.find('[') {
            let inner = s[i + 1..].strip_suffix(']').ok_or_else(|| bad("unclosed ["))?;
            for u in inner.split(',') {
                usedeps.push(parse_usedep(u).ok_or_else(|| bad("bad USE dependency"))?);
            }
            s = &s[..i];
        }
        let mut repo = None;
        if let Some(i) = s.find("::") {
            repo = Some(s[i + 2..].to_string());
            s = &s[..i];
        }
        let (mut slot, mut subslot) = (None, None);
        if let Some(i) = s.find(':') {
            let spec = s[i + 1..].trim_end_matches(['=', '*']);
            if !spec.is_empty() {
                match spec.split_once('/') {
                    Some((a, b)) => {
                        slot = Some(a.to_string());
                        subslot = Some(b.to_string());
                    }
                    None => slot = Some(spec.to_string()),
                }
            }
            s = &s[..i];
        }
        let (category, rest) = s.split_once('/').ok_or_else(|| bad("no category"))?;
        let (name, version) = if op.is_some() {
            let glob = rest.ends_with('*');
            let rest = rest.trim_end_matches('*');
            let (name, v) = split_pf(rest).ok_or_else(|| bad("operator without a version"))?;
            if glob {
                if op != Some(Op::Eq) {
                    return Err(bad("* needs ="));
                }
                op = Some(Op::EqGlob);
            }
            (name.to_string(), Some(v))
        } else {
            (rest.to_string(), None)
        };
        if category.is_empty() || name.is_empty() {
            return Err(bad("empty category or name"));
        }
        Ok(Atom {
            blocker,
            op,
            category: category.to_string(),
            name,
            version,
            slot,
            subslot,
            repo,
            usedeps,
            text: text.to_string(),
        })
    }

    /// `category/name`.
    pub fn cp(&self) -> String {
        format!("{}/{}", self.category, self.name)
    }

    /// Does the package match the name, version, slot and repository parts?
    /// USE dependencies are checked by [`Atom::use_ok`].
    pub fn matches(&self, c: &Candidate) -> bool {
        if c.category != self.category || c.name != self.name {
            return false;
        }
        if let Some(slot) = &self.slot
            && slot != c.slot {
                return false;
            }
        if let Some(sub) = &self.subslot
            && sub != c.subslot {
                return false;
            }
        if let Some(repo) = &self.repo
            && repo != c.repo {
                return false;
            }
        self.version_ok(c.version)
    }

    /// The version part alone (`package.provided` gives no slot or USE).
    pub fn version_ok(&self, have: &Version) -> bool {
        match (&self.op, &self.version) {
            (Some(op), Some(want)) => {
                match op {
                    Op::Lt => have < want,
                    Op::Le => have <= want,
                    Op::Eq => have == want,
                    Op::Ge => have >= want,
                    Op::Gt => have > want,
                    Op::Tilde => have.same_ignoring_revision(want),
                    Op::EqGlob => glob_match(have.as_str(), want.as_str()),
                }
            }
            _ => true,
        }
    }

    /// Checks the atom's USE dependencies; `parent` is the USE of the
    /// package that carries the dependency (for `foo?` and `foo=`).
    pub fn use_ok(&self, parent: &HashSet<String>, c: &Candidate) -> bool {
        self.usedeps.iter().all(|u| {
            // USE also has flags that the profile gives to every package and IUSE
            // does not name, as abi_x86_64: these are on, whatever the default.
            let enabled = if c.iuse.contains(&u.flag) || c.use_flags.contains(&u.flag) {
                c.use_flags.contains(&u.flag)
            } else {
                match u.default {
                    Some(d) => d,
                    None => return false,
                }
            };
            let p = parent.contains(&u.flag);
            match u.kind {
                UseKind::Enabled => enabled,
                UseKind::Disabled => !enabled,
                UseKind::IfEnabled => !p || enabled,
                UseKind::IfDisabled => p || !enabled,
                UseKind::Equal => enabled == p,
                UseKind::NotEqual => enabled != p,
            }
        })
    }
}

/// `=foo-1.2*` matches 1.2, 1.2.3 and 1.2_rc1, but not 1.20.
fn glob_match(have: &str, want: &str) -> bool {
    match have.strip_prefix(want) {
        Some("") => true,
        Some(rest) => {
            let next = rest.as_bytes()[0];
            !(want.as_bytes().last().is_some_and(u8::is_ascii_digit) && next.is_ascii_digit())
        }
        None => false,
    }
}

fn parse_usedep(u: &str) -> Option<UseDep> {
    let mut owned = u.trim().to_string();
    let mut default = None;
    for (mark, d) in [("(+)", true), ("(-)", false)] {
        if let Some(i) = owned.find(mark) {
            default = Some(d);
            owned.replace_range(i..i + 3, "");
        }
    }
    let u = owned.as_str();
    let (flag, kind) = if let Some(f) = u.strip_prefix('!').and_then(|f| f.strip_suffix('?')) {
        (f, UseKind::IfDisabled)
    } else if let Some(f) = u.strip_prefix('!').and_then(|f| f.strip_suffix('=')) {
        (f, UseKind::NotEqual)
    } else if let Some(f) = u.strip_suffix('?') {
        (f, UseKind::IfEnabled)
    } else if let Some(f) = u.strip_suffix('=') {
        (f, UseKind::Equal)
    } else if let Some(f) = u.strip_prefix('-') {
        (f, UseKind::Disabled)
    } else {
        (u, UseKind::Enabled)
    };
    if flag.is_empty() {
        return None;
    }
    Some(UseDep { flag: flag.to_string(), kind, default })
}

impl fmt::Display for Atom {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(&self.text)
    }
}

/// A dependency string after USE reduction.
#[allow(clippy::large_enum_variant)]
#[derive(Clone, Debug, PartialEq, Eq)]
pub enum Dep {
    Atom(Atom),
    AnyOf(Vec<Dep>),
    All(Vec<Dep>),
}

impl Dep {
    /// Parses a dependency string. Any `flag? ( )` group left in it is
    /// evaluated against `use_flags`.
    pub fn parse(text: &str, use_flags: &HashSet<String>) -> Result<Vec<Dep>, String> {
        let tokens: Vec<&str> = text.split_whitespace().collect();
        let mut pos = 0;
        let deps = parse_group(&tokens, &mut pos, use_flags, text)?;
        if pos != tokens.len() {
            return Err(format!("unbalanced ) in '{text}'"));
        }
        Ok(deps)
    }

    /// Every atom in the tree, depth first.
    pub fn atoms<'a>(deps: &'a [Dep], out: &mut Vec<&'a Atom>) {
        for d in deps {
            match d {
                Dep::Atom(a) => out.push(a),
                Dep::AnyOf(v) | Dep::All(v) => Dep::atoms(v, out),
            }
        }
    }
}

fn parse_group(
    tokens: &[&str],
    pos: &mut usize,
    use_flags: &HashSet<String>,
    text: &str,
) -> Result<Vec<Dep>, String> {
    let mut out = Vec::new();
    while *pos < tokens.len() {
        let t = tokens[*pos];
        *pos += 1;
        match t {
            ")" => {
                *pos -= 1;
                return Ok(out);
            }
            "(" => {
                let inner = parse_group(tokens, pos, use_flags, text)?;
                expect_close(tokens, pos, text)?;
                out.push(Dep::All(inner));
            }
            "||" => {
                if tokens.get(*pos) != Some(&"(") {
                    return Err(format!("|| without ( in '{text}'"));
                }
                *pos += 1;
                let inner = parse_group(tokens, pos, use_flags, text)?;
                expect_close(tokens, pos, text)?;
                out.push(Dep::AnyOf(inner));
            }
            cond if cond.ends_with('?') => {
                if tokens.get(*pos) != Some(&"(") {
                    return Err(format!("{cond} without ( in '{text}'"));
                }
                *pos += 1;
                let inner = parse_group(tokens, pos, use_flags, text)?;
                expect_close(tokens, pos, text)?;
                let flag = cond.trim_end_matches('?');
                let on = match flag.strip_prefix('!') {
                    Some(f) => !use_flags.contains(f),
                    None => use_flags.contains(flag),
                };
                if on {
                    out.push(Dep::All(inner));
                }
            }
            atom => out.push(Dep::Atom(Atom::parse(atom)?)),
        }
    }
    Ok(out)
}

fn expect_close(tokens: &[&str], pos: &mut usize, text: &str) -> Result<(), String> {
    if tokens.get(*pos) == Some(&")") {
        *pos += 1;
        Ok(())
    } else {
        Err(format!("missing ) in '{text}'"))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn set(items: &[&str]) -> HashSet<String> {
        items.iter().map(|s| s.to_string()).collect()
    }

    fn check(atom: &str, cpv: &str, slot: &str) -> bool {
        let c = crate::version::Cpv::parse(cpv).unwrap();
        let empty = HashSet::new();
        Atom::parse(atom).unwrap().matches(&Candidate {
            category: &c.category,
            name: &c.name,
            version: &c.version,
            slot,
            subslot: slot,
            repo: "yoicore",
            use_flags: &empty,
            iuse: &empty,
        })
    }

    #[test]
    fn operators_and_slots() {
        assert!(check("dev-libs/foo", "dev-libs/foo-1.0", "0"));
        assert!(check(">=dev-libs/foo-1.0", "dev-libs/foo-1.0", "0"));
        assert!(!check(">dev-libs/foo-1.0", "dev-libs/foo-1.0", "0"));
        assert!(check("<dev-libs/foo-2", "dev-libs/foo-1.9", "0"));
        assert!(check("~dev-libs/foo-1.0", "dev-libs/foo-1.0-r3", "0"));
        assert!(check("=dev-libs/foo-1.2*", "dev-libs/foo-1.2.5", "0"));
        assert!(!check("=dev-libs/foo-1.2*", "dev-libs/foo-1.20", "0"));
        assert!(check("dev-libs/foo:2", "dev-libs/foo-2.1", "2"));
        assert!(!check("dev-libs/foo:2", "dev-libs/foo-3.0", "3"));
        assert!(check("dev-libs/foo:=", "dev-libs/foo-3.0", "3"));
        assert!(check("sys-devel/llvm:22=", "sys-devel/llvm-22.1.0", "22"));
        assert!(!check("dev-libs/bar", "dev-libs/foo-1", "0"));
        assert!(check("x11-libs/gtk+:3[X]", "x11-libs/gtk+-3.24.49", "3"));
    }

    #[test]
    fn blockers_and_repo() {
        let a = Atom::parse("!!<dev-libs/foo-2::gentoo").unwrap();
        assert_eq!(a.blocker, Blocker::Strong);
        assert_eq!(a.repo.as_deref(), Some("gentoo"));
        assert_eq!(Atom::parse("!dev-libs/foo").unwrap().blocker, Blocker::Weak);
        assert!(Atom::parse(">=dev-libs/foo").is_err());
        assert!(Atom::parse("foo").is_err());
    }

    #[test]
    fn use_dependencies() {
        let a = Atom::parse("media-libs/mesa[X,-wayland,vulkan?,!gles?,llvm=,zstd(+)]").unwrap();
        let ver = crate::version::Version::parse("25.0").unwrap();
        let iuse = set(&["X", "wayland", "vulkan", "gles", "llvm"]);
        let on = set(&["X", "vulkan", "llvm"]);
        let c = Candidate {
            category: "media-libs",
            name: "mesa",
            version: &ver,
            slot: "0",
            subslot: "0",
            repo: "yoicore",
            use_flags: &on,
            iuse: &iuse,
        };
        assert!(a.use_ok(&set(&["vulkan", "llvm"]), &c));
        assert!(!a.use_ok(&set(&["vulkan"]), &c), "llvm= with parent -llvm");
        let b = Atom::parse("media-libs/mesa[zstd]").unwrap();
        assert!(!b.use_ok(&set(&[]), &c), "flag outside IUSE without default");
        // The profile gives abi_x86_64 to every package: IUSE need not name it.
        let c = Candidate { use_flags: &set(&["abi_x86_64"]), iuse: &set(&[]), ..c };
        assert!(Atom::parse("media-libs/mesa[abi_x86_64(-),abi_x86_32(-)?]").unwrap().use_ok(&set(&[]), &c));
    }

    #[test]
    fn dependency_strings() {
        let deps = Dep::parse(
            "dev-libs/a || ( dev-libs/b dev-libs/c ) ssl? ( dev-libs/openssl ) !ssl? ( dev-libs/x )",
            &set(&["ssl"]),
        )
        .unwrap();
        assert_eq!(deps.len(), 3);
        assert!(matches!(&deps[1], Dep::AnyOf(v) if v.len() == 2));
        let mut atoms = Vec::new();
        Dep::atoms(&deps, &mut atoms);
        let names: Vec<String> = atoms.iter().map(|a| a.cp()).collect();
        assert_eq!(names, ["dev-libs/a", "dev-libs/b", "dev-libs/c", "dev-libs/openssl"]);
        assert!(Dep::parse("( dev-libs/a", &set(&[])).is_err());
        assert!(Dep::parse("dev-libs/a )", &set(&[])).is_err());
        assert!(Dep::parse("", &set(&[])).unwrap().is_empty());
    }
}
