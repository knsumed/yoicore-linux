// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! Dependency resolution on binary packages, pacman style: one version per
//! package and slot, the best one in the index, installed packages kept
//! when they already satisfy a dependency (architecture C50).

use crate::atom::{Atom, Blocker, Dep};
use crate::index::{cp_of, main_ones, Index, Pkg};
use crate::vdb::Installed;
use std::collections::{HashMap, HashSet};

/// One package to install, in order: dependencies come first.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Step {
    /// Position of the package in the index.
    pub pkg: usize,
    /// Position of the installed package it replaces, if any.
    pub replaces: Option<usize>,
}

#[derive(Debug, Default)]
pub struct Plan {
    pub steps: Vec<Step>,
    /// Targets already installed at the best version.
    pub up_to_date: Vec<String>,
    pub warnings: Vec<String>,
}

pub struct Resolver<'a> {
    index: &'a Index,
    installed: &'a [Installed],
    installed_by_cp: HashMap<&'a str, Vec<usize>>,
    planned: HashMap<(String, String), usize>,
    planned_by_cp: HashMap<String, Vec<usize>>,
    order: Vec<usize>,
    blockers: Vec<(Atom, String, HashSet<String>)>,
    errors: Vec<String>,
    pub reinstall: bool,
    /// `category/name` of the packages the user keeps at their version.
    pub held: HashSet<String>,
}

impl<'a> Resolver<'a> {
    pub fn new(index: &'a Index, installed: &'a [Installed]) -> Self {
        let mut installed_by_cp: HashMap<&str, Vec<usize>> = HashMap::new();
        for (i, inst) in installed.iter().enumerate() {
            installed_by_cp.entry(cp_of(&inst.pkg.cpv)).or_default().push(i);
        }
        Resolver {
            index,
            installed,
            installed_by_cp,
            planned: HashMap::new(),
            planned_by_cp: HashMap::new(),
            order: Vec::new(),
            blockers: Vec::new(),
            errors: Vec::new(),
            reinstall: false,
            held: HashSet::new(),
        }
    }

    /// Turns a word typed by the user into an atom: `firefox-bin`,
    /// `www-client/firefox-bin`, `>=dev-libs/foo-2`.
    pub fn target_atom(&self, word: &str) -> Result<Atom, String> {
        if word.contains('/') {
            let a = Atom::parse(word)?;
            if !self.index.contains_cp(&a.cp()) {
                return Err(format!("{}: not in the repository{}", a.cp(), self.did_you_mean(&a.name)));
            }
            return Ok(a);
        }
        match main_ones(self.index.cps_named(word)).as_slice() {
            [] => Err(format!("{word}: not in the repository{}", self.did_you_mean(word))),
            [one] => Atom::parse(one),
            many => Err(format!("{word} is ambiguous: {}", many.join(", "))),
        }
    }

    fn did_you_mean(&self, name: &str) -> String {
        match self.index.near(name).as_slice() {
            [] => format!(" (try: yoi search {name})"),
            near => format!(". Did you mean {}?", near.join(", ")),
        }
    }

    /// Plans the installation of the given targets.
    pub fn install(mut self, targets: &[Atom]) -> Result<Plan, Vec<String>> {
        let mut plan = Plan::default();
        let none = HashSet::new();
        for t in targets {
            let best = self.index.versions(&t.cp()).position(|p| {
                t.matches(&p.candidate()) && t.use_ok(&none, &p.candidate())
            });
            let Some(pos) = best else {
                self.errors.push(format!("{t}: no package in the repository matches"));
                continue;
            };
            let i = self.index_pos(&t.cp(), pos);
            let p = &self.index.pkgs[i];
            let current = self.installed_same_slot(p).map(|j| &self.installed[j].pkg);
            if !self.reinstall && current.is_some_and(|c| same_build(c, p)) {
                plan.up_to_date.push(p.cpv.clone());
                continue;
            }
            self.pick(i, "the command line");
        }
        self.finish(plan)
    }

    /// Plans the update of every installed package to the best version in
    /// its slot.
    pub fn update_all(mut self) -> Result<Plan, Vec<String>> {
        let mut plan = Plan::default();
        for inst in self.installed {
            let cur = &inst.pkg;
            let cp = cp_of(&cur.cpv);
            let best = self
                .index
                .versions(cp)
                .position(|p| p.slot_name() == cur.slot_name());
            let Some(pos) = best else {
                plan.warnings.push(format!("{}: not in the repository, kept", cur.cpv));
                continue;
            };
            let i = self.index_pos(cp, pos);
            let p = &self.index.pkgs[i];
            let newer = p.cpv().version > cur.cpv().version
                || (p.cpv().version == cur.cpv().version && p.build_id_num() > cur.build_id_num());
            if newer && self.held.contains(cp) {
                plan.warnings.push(format!("{} is held; {} is available", cur.cpv, p.cpv().version));
            } else if newer {
                self.pick(i, &cur.cpv.clone());
            }
        }
        self.finish(plan)
    }

    fn index_pos(&self, cp: &str, pos: usize) -> usize {
        self.index.version_ids(cp)[pos]
    }

    fn installed_same_slot(&self, p: &Pkg) -> Option<usize> {
        self.installed_by_cp
            .get(cp_of(&p.cpv))?
            .iter()
            .copied()
            .find(|&j| self.installed[j].pkg.slot_name() == p.slot_name())
    }

    fn pick(&mut self, i: usize, parent: &str) {
        let p = &self.index.pkgs[i];
        let cp = cp_of(&p.cpv).to_string();
        let key = (cp.clone(), p.slot_name().to_string());
        if let Some(&other) = self.planned.get(&key) {
            if other != i {
                self.errors.push(format!(
                    "{} (needed by {parent}) conflicts with {}: one version per slot",
                    p.cpv, self.index.pkgs[other].cpv
                ));
            }
            return;
        }
        if self.held.contains(&cp)
            && let Some(j) = self.installed_same_slot(p) {
                self.errors.push(format!(
                    "{} (needed by {parent}) would replace {}, which is held (yoi unhold {cp})",
                    p.cpv, self.installed[j].pkg.cpv
                ));
                return;
            }
        self.planned.insert(key, i);
        self.planned_by_cp.entry(cp).or_default().push(i);
        let use_flags = p.use_set().clone();
        let deps = |s: &str| Dep::parse(s, &use_flags);
        let first = format!("{} {}", p.rdepend, p.idepend);
        match deps(&first) {
            Ok(d) => self.resolve_all(&d, &use_flags, &p.cpv.clone()),
            Err(e) => self.errors.push(format!("{}: {e}", p.cpv)),
        }
        self.order.push(i);
        let p = &self.index.pkgs[i];
        match deps(&p.pdepend) {
            Ok(d) => self.resolve_all(&d, &use_flags, &p.cpv.clone()),
            Err(e) => self.errors.push(format!("{}: {e}", p.cpv)),
        }
    }

    fn resolve_all(&mut self, deps: &[Dep], use_flags: &HashSet<String>, parent: &str) {
        for d in deps {
            self.resolve_dep(d, use_flags, parent);
        }
    }

    fn resolve_dep(&mut self, dep: &Dep, use_flags: &HashSet<String>, parent: &str) {
        match dep {
            Dep::Atom(a) => self.resolve_atom(a, use_flags, parent),
            Dep::All(v) => self.resolve_all(v, use_flags, parent),
            Dep::AnyOf(v) => {
                if v.iter().any(|d| self.satisfied(d, use_flags)) {
                    return;
                }
                match v.iter().find(|d| self.available(d, use_flags)) {
                    Some(d) => self.resolve_dep(d, use_flags, parent),
                    None => self.errors.push(format!(
                        "{parent}: none of the alternatives of a || group is in the repository"
                    )),
                }
            }
        }
    }

    fn resolve_atom(&mut self, a: &Atom, use_flags: &HashSet<String>, parent: &str) {
        if a.blocker != Blocker::None {
            self.blockers.push((a.clone(), parent.to_string(), use_flags.clone()));
            return;
        }
        if self.satisfied_atom(a, use_flags) {
            return;
        }
        let cp = a.cp();
        let found = self
            .index
            .versions(&cp)
            .position(|p| a.matches(&p.candidate()) && a.use_ok(use_flags, &p.candidate()));
        match found {
            Some(pos) => {
                let i = self.index_pos(&cp, pos);
                self.pick(i, parent);
            }
            None if self.index.contains_cp(&cp) => self.errors.push(format!(
                "{a} (needed by {parent}): no version or USE combination in the repository matches"
            )),
            None => self.errors.push(format!("{a} (needed by {parent}): not in the repository")),
        }
    }

    fn satisfied_atom(&self, a: &Atom, use_flags: &HashSet<String>) -> bool {
        if a.blocker != Blocker::None {
            return true;
        }
        let cp = a.cp();
        let ok = |p: &Pkg| a.matches(&p.candidate()) && a.use_ok(use_flags, &p.candidate());
        self.planned_by_cp
            .get(&cp)
            .is_some_and(|v| v.iter().any(|&i| ok(&self.index.pkgs[i])))
            || self
                .installed_by_cp
                .get(cp.as_str())
                .is_some_and(|v| v.iter().any(|&j| ok(&self.installed[j].pkg)))
    }

    fn satisfied(&self, d: &Dep, use_flags: &HashSet<String>) -> bool {
        match d {
            Dep::Atom(a) => self.satisfied_atom(a, use_flags),
            Dep::All(v) => v.iter().all(|d| self.satisfied(d, use_flags)),
            Dep::AnyOf(v) => v.iter().any(|d| self.satisfied(d, use_flags)),
        }
    }

    fn available(&self, d: &Dep, use_flags: &HashSet<String>) -> bool {
        match d {
            Dep::Atom(a) => {
                a.blocker != Blocker::None
                    || self.satisfied_atom(a, use_flags)
                    || self.index.versions(&a.cp()).any(|p| {
                        a.matches(&p.candidate()) && a.use_ok(use_flags, &p.candidate())
                    })
            }
            Dep::All(v) => v.iter().all(|d| self.available(d, use_flags)),
            Dep::AnyOf(v) => v.iter().any(|d| self.available(d, use_flags)),
        }
    }

    fn finish(mut self, mut plan: Plan) -> Result<Plan, Vec<String>> {
        let replaced: HashSet<usize> = self
            .order
            .iter()
            .filter_map(|&i| self.installed_same_slot(&self.index.pkgs[i]))
            .collect();
        // Blockers of the new packages against everything that will be there.
        for (b, parent, use_flags) in &self.blockers {
            let hit = |p: &Pkg| {
                p.cpv != *parent && b.matches(&p.candidate()) && b.use_ok(use_flags, &p.candidate())
            };
            for &i in &self.order {
                if hit(&self.index.pkgs[i]) {
                    self.errors.push(format!("{parent} blocks {}", self.index.pkgs[i].cpv));
                }
            }
            for (j, inst) in self.installed.iter().enumerate() {
                if !replaced.contains(&j) && hit(&inst.pkg) {
                    self.errors.push(format!(
                        "{parent} blocks the installed {}: remove it first (yoi remove {})",
                        inst.pkg.cpv,
                        cp_of(&inst.pkg.cpv)
                    ));
                }
            }
        }
        // Blockers of the packages that stay against the new ones.
        for (j, inst) in self.installed.iter().enumerate() {
            if replaced.contains(&j) || !inst.pkg.rdepend.contains('!') {
                continue;
            }
            let use_flags = inst.pkg.use_set();
            let Ok(deps) = Dep::parse(&inst.pkg.rdepend, use_flags) else { continue };
            let mut atoms = Vec::new();
            Dep::atoms(&deps, &mut atoms);
            for b in atoms.into_iter().filter(|a| a.blocker != Blocker::None) {
                for &i in &self.order {
                    let c = self.index.pkgs[i].candidate();
                    if b.matches(&c) && b.use_ok(use_flags, &c) {
                        self.errors.push(format!(
                            "the installed {} blocks {}",
                            inst.pkg.cpv, self.index.pkgs[i].cpv
                        ));
                    }
                }
            }
        }
        if !self.errors.is_empty() {
            self.errors.dedup();
            return Err(self.errors);
        }
        let gone: HashSet<usize> = replaced;
        let new: Vec<&Pkg> = self.order.iter().map(|&i| &self.index.pkgs[i]).collect();
        for (user, what) in broken_without(self.installed, &gone, &new) {
            plan.warnings.push(format!("{user} needs {what}, which this change takes away"));
        }
        plan.steps = self
            .order
            .iter()
            .map(|&i| Step { pkg: i, replaces: self.installed_same_slot(&self.index.pkgs[i]) })
            .collect();
        Ok(plan)
    }
}

fn holds(d: &Dep, ok: &dyn Fn(&Atom) -> bool) -> bool {
    match d {
        Dep::Atom(a) => a.blocker != Blocker::None || ok(a),
        Dep::All(v) => v.iter().all(|d| holds(d, ok)),
        Dep::AnyOf(v) => v.iter().any(|d| holds(d, ok)),
    }
}

fn deps_of(p: &Pkg) -> Result<Vec<Dep>, String> {
    Dep::parse(&format!("{} {} {}", p.rdepend, p.pdepend, p.idepend), p.use_set())
}

fn show(d: &Dep) -> String {
    match d {
        Dep::Atom(a) => a.to_string(),
        Dep::All(v) => v.iter().map(show).collect::<Vec<_>>().join(" and "),
        Dep::AnyOf(v) => v.iter().map(show).collect::<Vec<_>>().join(" or "),
    }
}

/// What stops working when the packages at `gone` leave and `new` arrive:
/// (installed package, dependency it had and loses).
pub fn broken_without(installed: &[Installed], gone: &HashSet<usize>, new: &[&Pkg]) -> Vec<(String, String)> {
    let mut lost: HashSet<&str> = HashSet::new();
    let mut by_cp: HashMap<&str, Vec<(&Pkg, bool, bool)>> = HashMap::new(); // package, before, after
    for (j, i) in installed.iter().enumerate() {
        let cp = cp_of(&i.pkg.cpv);
        by_cp.entry(cp).or_default().push((&i.pkg, true, !gone.contains(&j)));
        if gone.contains(&j) {
            lost.insert(cp);
        }
    }
    for p in new {
        by_cp.entry(cp_of(&p.cpv)).or_default().push((p, false, true));
    }
    let mut out = Vec::new();
    for (j, user) in installed.iter().enumerate() {
        if gone.contains(&j) {
            continue;
        }
        let Ok(deps) = deps_of(&user.pkg) else { continue };
        for d in &deps {
            let mut atoms = Vec::new();
            Dep::atoms(std::slice::from_ref(d), &mut atoms);
            if !atoms.iter().any(|a| lost.contains(a.cp().as_str())) {
                continue;
            }
            let flags = user.pkg.use_set();
            let sat = |after: bool| {
                holds(d, &|a| {
                    by_cp.get(a.cp().as_str()).is_some_and(|v| {
                        v.iter().any(|(p, b, n)| {
                            (if after { *n } else { *b })
                                && a.matches(&p.candidate())
                                && a.use_ok(flags, &p.candidate())
                        })
                    })
                })
            };
            if sat(false) && !sat(true) {
                out.push((user.pkg.cpv.clone(), show(d)));
            }
        }
    }
    out
}

/// The installed packages at `start` and all they need, directly or not.
/// Every installed member of a `||` group counts as needed.
pub fn reach(installed: &[Installed], start: impl IntoIterator<Item = usize>) -> Result<HashSet<usize>, String> {
    let mut by_cp: HashMap<&str, Vec<usize>> = HashMap::new();
    for (j, i) in installed.iter().enumerate() {
        by_cp.entry(cp_of(&i.pkg.cpv)).or_default().push(j);
    }
    let mut todo: Vec<usize> = start.into_iter().collect();
    let mut seen: HashSet<usize> = todo.iter().copied().collect();
    while let Some(j) = todo.pop() {
        let p = &installed[j].pkg;
        let deps = deps_of(p).map_err(|e| format!("{}: {e}", p.cpv))?;
        let mut atoms = Vec::new();
        Dep::atoms(&deps, &mut atoms);
        for a in atoms.into_iter().filter(|a| a.blocker == Blocker::None) {
            for &k in by_cp.get(a.cp().as_str()).into_iter().flatten() {
                if a.matches(&installed[k].pkg.candidate()) && seen.insert(k) {
                    todo.push(k);
                }
            }
        }
    }
    Ok(seen)
}

/// Same version and same build of a package.
pub fn same_build(a: &Pkg, b: &Pkg) -> bool {
    a.cpv == b.cpv && a.build_id_num() == b.build_id_num()
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::vdb::Installed;

    fn index(entries: &[(&str, &str, &str)]) -> Index {
        let mut text = String::from("ARCH: amd64\nREPO: yoicore\n\n");
        for (cpv, slot, rdepend) in entries {
            text += &format!("CPV: {cpv}\nSLOT: {slot}\nRDEPEND: {rdepend}\nUSE: ssl\nIUSE: ssl\n\n");
        }
        Index::parse_packages(&text).unwrap()
    }

    fn installed(cpvs: &[(&str, &str)]) -> Vec<Installed> {
        cpvs.iter()
            .map(|(cpv, slot)| {
                let mut p = Pkg::default();
                p.set("CPV", cpv);
                p.set("SLOT", slot);
                Installed { pkg: p, dir: Default::default() }
            })
            .collect()
    }

    fn names(idx: &Index, plan: &Plan) -> Vec<String> {
        plan.steps.iter().map(|s| idx.pkgs[s.pkg].cpv.clone()).collect()
    }

    fn atoms(words: &[&str]) -> Vec<Atom> {
        words.iter().map(|w| Atom::parse(w).unwrap()).collect()
    }

    #[test]
    fn dependencies_come_first_and_best_version_wins() {
        let idx = index(&[
            ("app-misc/top-1", "0", "dev-libs/a >=dev-libs/b-2"),
            ("dev-libs/a-1", "0", "dev-libs/b"),
            ("dev-libs/b-1", "0", ""),
            ("dev-libs/b-2", "0", ""),
        ]);
        let plan = Resolver::new(&idx, &[]).install(&atoms(&["app-misc/top"])).unwrap();
        assert_eq!(names(&idx, &plan), ["dev-libs/b-2", "dev-libs/a-1", "app-misc/top-1"]);
    }

    #[test]
    fn installed_packages_satisfy_dependencies() {
        let idx = index(&[("app-misc/top-1", "0", "dev-libs/b"), ("dev-libs/b-2", "0", "")]);
        let inst = installed(&[("dev-libs/b-1", "0")]);
        let plan = Resolver::new(&idx, &inst).install(&atoms(&["app-misc/top"])).unwrap();
        assert_eq!(names(&idx, &plan), ["app-misc/top-1"]);
    }

    #[test]
    fn targets_already_current_are_skipped() {
        let idx = index(&[("dev-libs/b-2", "0", "")]);
        let inst = installed(&[("dev-libs/b-2", "0")]);
        let plan = Resolver::new(&idx, &inst).install(&atoms(&["dev-libs/b"])).unwrap();
        assert!(plan.steps.is_empty());
        assert_eq!(plan.up_to_date, ["dev-libs/b-2"]);
        let mut r = Resolver::new(&idx, &inst);
        r.reinstall = true;
        let plan = r.install(&atoms(&["dev-libs/b"])).unwrap();
        assert_eq!(plan.steps, [Step { pkg: 0, replaces: Some(0) }]);
    }

    #[test]
    fn any_of_prefers_what_is_installed() {
        let idx = index(&[
            ("app-misc/top-1", "0", "|| ( dev-libs/x dev-libs/y )"),
            ("dev-libs/x-1", "0", ""),
            ("dev-libs/y-1", "0", ""),
        ]);
        let plan = Resolver::new(&idx, &installed(&[("dev-libs/y-1", "0")]))
            .install(&atoms(&["app-misc/top"]))
            .unwrap();
        assert_eq!(names(&idx, &plan), ["app-misc/top-1"]);
        let plan = Resolver::new(&idx, &[]).install(&atoms(&["app-misc/top"])).unwrap();
        assert_eq!(names(&idx, &plan), ["dev-libs/x-1", "app-misc/top-1"]);
    }

    #[test]
    fn slots_and_cycles() {
        let idx = index(&[
            ("dev-lang/python-3.14.1", "3.14", "dev-libs/c"),
            ("dev-lang/python-3.13.9", "3.13", ""),
            ("dev-libs/c-1", "0", "dev-lang/python:3.14"),
        ]);
        let plan = Resolver::new(&idx, &[]).install(&atoms(&["dev-lang/python:3.13"])).unwrap();
        assert_eq!(names(&idx, &plan), ["dev-lang/python-3.13.9"]);
        let plan = Resolver::new(&idx, &[]).install(&atoms(&["dev-libs/c"])).unwrap();
        assert_eq!(names(&idx, &plan), ["dev-lang/python-3.14.1", "dev-libs/c-1"]);
    }

    #[test]
    fn missing_dependencies_and_blockers_are_errors() {
        let idx = index(&[
            ("app-misc/top-1", "0", "dev-libs/nothere"),
            ("app-misc/blk-1", "0", "!dev-libs/b"),
            ("dev-libs/b-1", "0", ""),
        ]);
        let err = Resolver::new(&idx, &[]).install(&atoms(&["app-misc/top"])).unwrap_err();
        assert!(err[0].contains("dev-libs/nothere (needed by app-misc/top-1): not in the repository"));
        let err = Resolver::new(&idx, &installed(&[("dev-libs/b-1", "0")]))
            .install(&atoms(&["app-misc/blk"]))
            .unwrap_err();
        assert!(err[0].contains("blocks the installed dev-libs/b-1"), "{err:?}");
    }

    #[test]
    fn blockers_honour_use_dependencies() {
        // libglvnd's `!media-libs/mesa[-libglvnd(+)]`: only a mesa without the flag is blocked.
        let idx = index(&[
            ("app-misc/off-1", "0", "!dev-libs/b[-ssl] dev-libs/b"),
            ("app-misc/on-1", "0", "!dev-libs/b[ssl(+)] dev-libs/b"),
            ("dev-libs/b-1", "0", ""),
        ]);
        let plan = Resolver::new(&idx, &[]).install(&atoms(&["app-misc/off"])).unwrap();
        assert_eq!(names(&idx, &plan), ["dev-libs/b-1", "app-misc/off-1"]);
        let err = Resolver::new(&idx, &[]).install(&atoms(&["app-misc/on"])).unwrap_err();
        assert!(err[0].contains("app-misc/on-1 blocks dev-libs/b-1"), "{err:?}");
    }

    #[test]
    fn update_all_upgrades_within_the_slot() {
        let idx = index(&[
            ("dev-libs/b-2", "0", "dev-libs/new"),
            ("dev-libs/new-1", "0", ""),
            ("dev-lang/python-3.14.1", "3.14", ""),
            ("dev-lang/python-3.13.9", "3.13", ""),
        ]);
        let inst = installed(&[
            ("dev-libs/b-1", "0"),
            ("dev-lang/python-3.13.8", "3.13"),
            ("app-misc/local-1", "0"),
        ]);
        let plan = Resolver::new(&idx, &inst).update_all().unwrap();
        assert_eq!(
            names(&idx, &plan),
            ["dev-libs/new-1", "dev-libs/b-2", "dev-lang/python-3.13.9"]
        );
        assert_eq!(plan.warnings, ["app-misc/local-1: not in the repository, kept"]);
    }

    #[test]
    fn target_words() {
        let idx = index(&[("dev-libs/foo-1", "0", ""), ("app-misc/foo-1", "0", ""), ("dev-libs/bar-1", "0", "")]);
        let r = Resolver::new(&idx, &[]);
        assert_eq!(r.target_atom("bar").unwrap().cp(), "dev-libs/bar");
        assert!(r.target_atom("foo").unwrap_err().contains("ambiguous"));
        assert!(r.target_atom("zzz").is_err());
        assert!(r.target_atom("dev-libs/zzz").is_err());
    }
}
