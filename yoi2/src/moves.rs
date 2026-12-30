// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! Packages that got another category or name (C118): `move old new` lines,
//! oldest first, in a file of app-misc/yoicore-sets.

use crate::atom::Atom;
use crate::index::cp_of;
use crate::vdb::Installed;
use crate::world::config_text;
use std::io;
use std::path::Path;

pub const MOVES: &str = "usr/share/yoicore/repo/profiles/moves";

/// Old and new `category/name`.
pub type Moves = Vec<(String, String)>;

pub fn read(root: &Path) -> io::Result<Moves> {
    let text = config_text(&root.join(MOVES))?;
    let line = |l: &str| match l.split('#').next()?.split_whitespace().collect::<Vec<_>>()[..] {
        ["move", old, new] => Some((old.to_string(), new.to_string())),
        _ => None,
    };
    Ok(text.lines().filter_map(line).collect())
}

/// The names that the package in `word` (an atom) got since, oldest first.
pub fn later(word: &str, moves: &Moves) -> Vec<String> {
    let mut out = Vec::new();
    let mut word = word.to_string();
    for (old, new) in moves {
        if word.contains(old) && Atom::parse(&word).is_ok_and(|a| a.cp() == *old) {
            word = word.replacen(old, new, 1);
            out.push(word.clone());
        }
    }
    out
}

/// The moves that were made where `has` looks: only a new name is there.
pub fn made(moves: &Moves, has: &dyn Fn(&str) -> bool) -> Moves {
    let gone = moves.iter().map(|(old, _)| old).filter(|old| !has(old));
    gone.filter_map(|old| Some((old.clone(), later(old, moves).into_iter().rfind(|n| has(n))?))).collect()
}

/// `word` with the name of now.
pub fn renamed(word: &str, made: &Moves) -> String {
    later(word, made).pop().unwrap_or_else(|| word.to_string())
}

/// Gives the packages, and what they need, the names of now. Before anything
/// asks for their versions.
pub fn rename(all: &mut [Installed], made: &Moves) {
    for p in all.iter_mut().map(|i| &mut i.pkg) {
        if let Some((old, new)) = made.iter().find(|m| m.0 == cp_of(&p.cpv)) {
            p.cpv = p.cpv.replacen(old, new, 1);
        }
        for deps in [&mut p.rdepend, &mut p.pdepend, &mut p.idepend] {
            if made.iter().any(|m| deps.contains(&m.0)) {
                *deps = deps.split_whitespace().map(|w| renamed(w, made)).collect::<Vec<_>>().join(" ");
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::index::Pkg;

    #[test]
    fn a_name_follows_its_moves() {
        let m = |list: &[(&str, &str)]| -> Moves { list.iter().map(|(a, b)| (a.to_string(), b.to_string())).collect() };
        let all = m(&[("a/x", "b/x"), ("b/x", "b/y"), ("c/z", "d/z")]);
        assert_eq!(later(">=a/x-1:2[ssl]", &all), [">=b/x-1:2[ssl]", ">=b/y-1:2[ssl]"]);
        assert!(later("a/x-bin", &all).is_empty() && later("@a/x", &all).is_empty());
        // The repository made the first move only; c/z is still there.
        let now = made(&all, &|n| ["b/x", "c/z", "d/z"].contains(&n));
        assert_eq!(now, m(&[("a/x", "b/x")]));
        let mut pkg = Pkg::default();
        pkg.set("CPV", "a/x-1-r2");
        pkg.set("RDEPEND", "ssl? ( !a/x-bin a/x:0= ) || ( c/z a/x[y(+)] )");
        let mut inst = [Installed { pkg, dir: Default::default() }];
        rename(&mut inst, &now);
        assert_eq!(inst[0].pkg.cpv, "b/x-1-r2");
        assert_eq!(inst[0].pkg.rdepend, "ssl? ( !a/x-bin b/x:0= ) || ( c/z b/x[y(+)] )");
    }
}
