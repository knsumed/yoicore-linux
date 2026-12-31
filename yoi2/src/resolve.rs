// Copyright 2026 yoiCore-linux contributors
// SPDX-License-Identifier: GPL-2.0-only
//! Dependency resolution on binary packages (architecture C50): the best
//! version of each package and slot, installed packages kept when they
//! already satisfy a dependency.
//!
//! What counts is the system after the change: nothing installed may lose a
//! dependency, nothing new may lack one. An attempt follows the dependencies
//! from what is wanted; when a package turns out to be impossible, it is
//! ruled out with the reason and the next attempt does without it. The whole
//! request fails only if that reaches what the user asked for.

use crate::atom::{Atom, Blocker, Dep};
use crate::index::{cp_of, main_ones, Index, Pkg};
use crate::vdb::Installed;
use crate::version::Cpv;
use std::cell::{Cell, OnceCell, RefCell};
use std::collections::{BTreeMap, BTreeSet, HashMap, HashSet, VecDeque};

/// One package to install, in order: dependencies come first.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Step {
    /// Position of the package in the index.
    pub pkg: usize,
    /// Position of the installed package it replaces, if any.
    pub replaces: Option<usize>,
    /// Installed packages that go because this one blocks them, and whether
    /// they must be gone before it is there (`!!`).
    pub removes: Vec<(usize, bool)>,
}

#[derive(Debug, Default)]
pub struct Plan {
    pub steps: Vec<Step>,
    /// Targets already installed at the best version.
    pub up_to_date: Vec<String>,
    pub warnings: Vec<String>,
    /// How many updates are left out, and because of which packages.
    pub waiting: Option<String>,
}

/// What a package needs, parsed once.
struct Deps {
    /// RDEPEND and IDEPEND: installed before it.
    first: Vec<Dep>,
    /// PDEPEND: after it.
    post: Vec<Dep>,
    blockers: Vec<Atom>,
}

impl Deps {
    fn all(&self) -> impl Iterator<Item = &Dep> {
        self.first.iter().chain(&self.post)
    }
}

/// A package of the system that is being worked out.
#[derive(Clone, Copy, PartialEq, Eq, Hash)]
enum At {
    New(usize),
    Old(usize),
}

/// Packages of the index to install, and installed ones to complete.
type Wanted = (Vec<usize>, Vec<usize>);

/// Packages of the index that cannot be used, and why.
type Ruled = HashMap<usize, String>;

/// Why an attempt ended.
enum Stop {
    /// These cannot be installed, whatever else is chosen.
    RuleOut(Ruled),
    /// One of these has to go; the best guess first.
    OneOf(Vec<(usize, String)>),
    Fail(Vec<String>),
}

/// The system as one attempt makes it.
#[derive(Default)]
struct State<'s> {
    planned: HashMap<(&'s str, &'s str), usize>,
    by_cp: HashMap<&'s str, Vec<usize>>,
    order: Vec<usize>,
    /// Installed packages and the planned one that takes their slot.
    replaced: HashMap<usize, usize>,
    /// Installed packages and the planned one that blocks them.
    gone: BTreeMap<usize, (usize, bool)>,
    todo: VecDeque<At>,
    /// `||` groups wait until all that is certain is planned.
    groups: VecDeque<(At, &'s Dep)>,
    looked_at: HashSet<usize>,
    /// What earlier attempts ruled out, and what this one adds.
    ruled: Ruled,
    impossible: Ruled,
    notes: BTreeSet<String>,
}

impl State<'_> {
    fn stays(&self, j: usize) -> bool {
        !self.replaced.contains_key(&j) && !self.gone.contains_key(&j)
    }

    /// The planned package that makes the installed one go.
    fn cause(&self, j: usize) -> Option<usize> {
        self.replaced.get(&j).copied().or(self.gone.get(&j).map(|g| g.0))
    }
}

pub struct Resolver<'a> {
    index: &'a Index,
    installed: &'a [Installed],
    installed_by_cp: HashMap<&'a str, Vec<usize>>,
    new_deps: Vec<OnceCell<Result<Deps, String>>>,
    old_deps: Vec<OnceCell<Result<Deps, String>>>,
    /// Installed packages by the names in their dependencies.
    users: OnceCell<HashMap<String, Vec<usize>>>,
    targets: Vec<usize>,
    /// Packages of the index that could not come, each with the installed one
    /// that has no newer build for them.
    culprits: RefCell<BTreeSet<(usize, usize)>>,
    pub reinstall: bool,
    /// `category/name` of the packages the user keeps at their version.
    pub held: HashSet<String>,
    /// Installed by an update that was interrupted: they are installed again,
    /// `category/name-version`.
    pub unfinished: HashSet<String>,
    /// Installed under an old name: they are installed again (C118).
    pub moved: HashSet<usize>,
    /// What the user asked for and the base system: never removed for a
    /// blocker, and updated to new slots.
    pub roots: Vec<Atom>,
    /// `package.provided`.
    pub provided: Vec<Cpv>,
}

/// Attempts before giving up; each one rules out at least one package.
const ATTEMPTS: usize = 500;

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
            new_deps: (0..index.pkgs.len()).map(|_| OnceCell::new()).collect(),
            old_deps: installed.iter().map(|_| OnceCell::new()).collect(),
            users: OnceCell::new(),
            targets: Vec::new(),
            culprits: RefCell::default(),
            reinstall: false,
            held: HashSet::new(),
            unfinished: HashSet::new(),
            moved: HashSet::new(),
            roots: Vec::new(),
            provided: Vec::new(),
        }
    }

    /// Whether [`Resolver::update_all`] has anything to look at: a quick answer
    /// for the usual case.
    pub fn any_update(&self) -> bool {
        !self.updates(&Ruled::new()).is_empty()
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
    pub fn install(&mut self, targets: &[Atom]) -> Result<Plan, Vec<String>> {
        let mut plan = Plan::default();
        let mut errors = Vec::new();
        let mut current = Vec::new();
        for t in targets {
            let best = self.index.version_ids(&t.cp()).find(|&i| self.fits(t, &HashSet::new(), &self.index.pkgs[i]));
            let Some(i) = best else {
                errors.push(format!("{t}: no package in the repository matches"));
                continue;
            };
            let p = &self.index.pkgs[i];
            match self.installed_same_slot(p) {
                Some(j) if !self.reinstall && !self.unfinished.contains(&p.cpv) && !self.moved.contains(&j)
                    && self.installed[j].pkg.cpv == p.cpv && !p.updates(&self.installed[j].pkg) => {
                    plan.up_to_date.push(p.cpv.clone());
                    current.push(j);
                }
                // The same version once more does not break the hold.
                _ => match self.over_held(i).filter(|&j| !self.unfinished.contains(&p.cpv) || self.installed[j].pkg.cpv != p.cpv) {
                    Some(j) => errors.push(self.held_text(i, j, "the command line")),
                    None => self.targets.push(i),
                },
            }
        }
        if !errors.is_empty() {
            return Err(errors);
        }
        let state = self.solve(&|_| (self.targets.clone(), current.clone()), Ruled::new(), &Cell::new(ATTEMPTS))?;
        let plan = self.finish(state, plan);
        self.targets.clear(); // for `update_all` after it
        Ok(plan)
    }

    /// Plans the update of every installed package to the best version in
    /// its slot, and of what the user asked for to the best slot. What
    /// cannot be updated is kept, with a note.
    pub fn update_all(self) -> Result<Plan, Vec<String>> {
        let everything = || (0..self.installed.len()).collect();
        let state = self.solve(&|ruled| (self.updates(ruled), everything()), Ruled::new(), &Cell::new(ATTEMPTS))?;
        let mut plan = Plan::default();
        for (j, inst) in self.installed.iter().enumerate() {
            let cur = &inst.pkg;
            let mut same_slot = self.in_slot(cur).map(|i| &self.index.pkgs[i]).peekable();
            if same_slot.peek().is_none() && state.stays(j) {
                plan.warnings.push(format!("{}: not in the repository, kept", cur.cpv));
            } else if self.unfinished.contains(&cur.cpv) && state.stays(j) && !self.in_slot(cur).any(|i| self.index.pkgs[i].cpv == cur.cpv) {
                plan.warnings.push(format!("{} is not installed again: this version is no longer in the repository", cur.cpv));
            }
            if self.held.contains(cp_of(&cur.cpv))
                && let Some(p) = same_slot.find(|p| p.updates(cur)).or_else(|| self.newer_kernel(j)) {
                    plan.warnings.push(format!("{} is held; {} is available", cur.cpv, p.cpv().version));
                }
        }
        let mut left = 0;
        for i in self.updates(&Ruled::new()) {
            if let Some(why) = state.ruled.get(&i) {
                let note = format!("{} is left out: {why}", self.index.pkgs[i].cpv);
                if !plan.warnings.contains(&note) {
                    plan.warnings.push(note);
                    left += 1;
                }
            }
        }
        plan.waiting = (left > 0).then(|| self.waiting(&state, left));
        Ok(self.finish(state, plan))
    }

    /// One line for the user: `n` updates are left out, and what to do.
    fn waiting(&self, s: &State, n: usize) -> String {
        let culprits = self.culprits.borrow();
        let why: BTreeSet<String> = culprits
            .iter()
            .filter(|(i, _)| s.ruled.contains_key(i))
            .map(|&(_, j)| {
                let p = &self.installed[j].pkg;
                let cp = cp_of(&p.cpv);
                if self.held.contains(cp) {
                    format!("{cp} is held (sudo yoi unhold {cp})")
                } else if self.in_slot(p).next().is_some() {
                    format!("{cp} has no new build yet (try again in some days)")
                } else {
                    let name = if self.index.contains_cp(cp) { format!("{cp}:{}", p.slot_name()) } else { cp.into() };
                    format!("{name} is no longer in the repository (sudo yoi remove {name})")
                }
            })
            .collect();
        let why = if why.is_empty() { "they do not fit what is installed".into() } else { Vec::from_iter(why).join("; ") };
        format!("{n} {} to wait: {why}", if n == 1 { "update has" } else { "updates have" })
    }

    /// What `update_all` starts from.
    fn updates(&self, ruled: &Ruled) -> Vec<usize> {
        let usable = |i: &usize| !ruled.contains_key(i);
        let mut out: Vec<usize> = Vec::new();
        for (j, inst) in self.installed.iter().enumerate().filter(|(_, i)| !self.held.contains(cp_of(&i.pkg.cpv))) {
            out.extend(self.in_slot(&inst.pkg).filter(usable).find(|&i| {
                let p = &self.index.pkgs[i];
                self.moved.contains(&j) || if self.reinstall { p.newer_than(&inst.pkg) } else { p.updates(&inst.pkg) }
            }));
        }
        for a in self.roots.iter().filter(|a| a.slot.is_none() && !self.held.contains(&a.cp())) {
            let cp = a.cp();
            let have = self.old_ones(&cp).filter(|&j| a.matches(&self.installed[j].pkg.candidate()));
            let Some(have) = have.map(|j| &self.installed[j].pkg.cpv().version).max() else { continue };
            let best = self.index.version_ids(&cp).filter(usable);
            let Some(i) = best.into_iter().find(|&i| a.matches(&self.index.pkgs[i].candidate())) else { continue };
            // shortcut: an atom like `<foo-3` does not limit the update within
            // the slot; `yoi hold` does.
            if self.index.pkgs[i].cpv().version > *have && !out.iter().any(|&o| self.key(o) == self.key(i)) {
                out.push(i);
            }
        }
        for p in self.installed.iter().map(|i| &i.pkg).filter(|p| self.unfinished.contains(&p.cpv)) {
            if !out.iter().any(|&o| self.key(o) == (cp_of(&p.cpv), p.slot_name())) {
                out.extend(self.in_slot(p).filter(usable).find(|&i| self.index.pkgs[i].cpv == p.cpv));
            }
        }
        out
    }

    /// Attempts until one holds. `wanted`: the packages to install and the
    /// installed ones whose dependencies must be there.
    fn solve<'s>(
        &'s self,
        wanted: &dyn Fn(&Ruled) -> Wanted,
        mut ruled: Ruled,
        left: &Cell<usize>,
    ) -> Result<State<'s>, Vec<String>> {
        loop {
            if left.get() == 0 {
                return Err(vec!["too many conflicts between packages: no solution found".into()]);
            }
            left.set(left.get() - 1);
            match self.attempt(wanted(&ruled), &ruled) {
                Ok(state) => return Ok(state),
                Err(Stop::Fail(why)) => return Err(why),
                Err(Stop::RuleOut(more)) => ruled.extend(more),
                Err(Stop::OneOf(mut choices)) => {
                    let last = choices.pop().expect("never empty");
                    let mut first_error = None;
                    for (i, why) in choices {
                        let mut without = ruled.clone();
                        without.insert(i, why);
                        match self.solve(wanted, without, left) {
                            Ok(r) => return Ok(r),
                            Err(e) => first_error.get_or_insert(e),
                        };
                    }
                    ruled.insert(last.0, last.1);
                    if let Some(e) = first_error {
                        return self.solve(wanted, ruled, left).map_err(|_| e);
                    }
                }
            }
        }
    }

    fn attempt<'s>(&'s self, (new, old): Wanted, ruled: &Ruled) -> Result<State<'s>, Stop> {
        let bad: BTreeSet<&String> = new.iter().filter_map(|i| ruled.get(i)).collect();
        if !bad.is_empty() {
            return Err(Stop::Fail(bad.into_iter().cloned().collect()));
        }
        let mut s = State { ruled: ruled.clone(), ..State::default() };
        for i in new {
            match s.planned.get(&self.key(i)) {
                Some(&o) if o != i => {
                    let (a, b) = (&self.index.pkgs[i].cpv, &self.index.pkgs[o].cpv);
                    return Err(Stop::Fail(vec![format!("{a} conflicts with {b}: one version per slot")]));
                }
                _ => self.pick(&mut s, i),
            }
        }
        for j in old {
            self.look_at(&mut s, j);
        }
        loop {
            if let Some(at) = s.todo.pop_front() {
                if matches!(at, At::Old(j) if !s.stays(j)) {
                    continue;
                }
                match (self.deps(at), at) {
                    (Ok(deps), _) => {
                        for d in deps.all() {
                            self.need(&mut s, at, d)?;
                        }
                    }
                    (Err(e), At::New(i)) => {
                        s.impossible.insert(i, format!("{}: {e}", self.index.pkgs[i].cpv));
                    }
                    (Err(_), At::Old(_)) => {}
                }
            } else if !s.impossible.is_empty() {
                return Err(Stop::RuleOut(s.impossible));
            } else if let Some((at, d)) = s.groups.pop_front() {
                self.choose(&mut s, at, d)?;
            } else if !self.check(&mut s)? {
                return Ok(s);
            }
        }
    }

    fn pkg(&self, at: At) -> &'a Pkg {
        match at {
            At::New(i) => &self.index.pkgs[i],
            At::Old(j) => &self.installed[j].pkg,
        }
    }

    fn deps(&self, at: At) -> &Result<Deps, String> {
        let cell = match at {
            At::New(i) => &self.new_deps[i],
            At::Old(j) => &self.old_deps[j],
        };
        cell.get_or_init(|| {
            let p = self.pkg(at);
            let first = Dep::parse(&format!("{} {}", p.rdepend, p.idepend), p.use_set())?;
            let post = Dep::parse(&p.pdepend, p.use_set())?;
            let mut atoms = Vec::new();
            Dep::atoms(&first, &mut atoms);
            Dep::atoms(&post, &mut atoms);
            let blockers = atoms.into_iter().filter(|a| a.blocker != Blocker::None).cloned().collect();
            Ok(Deps { first, post, blockers })
        })
    }

    fn key(&self, i: usize) -> (&'a str, &'a str) {
        let p = &self.index.pkgs[i];
        (cp_of(&p.cpv), p.slot_name())
    }

    fn fits(&self, a: &Atom, flags: &HashSet<String>, p: &Pkg) -> bool {
        a.matches(&p.candidate()) && a.use_ok(flags, &p.candidate())
    }

    fn old_ones(&self, cp: &str) -> impl Iterator<Item = usize> {
        self.installed_by_cp.get(cp).into_iter().flatten().copied()
    }

    fn installed_same_slot(&self, p: &Pkg) -> Option<usize> {
        // A cut can leave two versions there: the other one has to go.
        let same = self.old_ones(cp_of(&p.cpv)).filter(|&j| self.installed[j].pkg.slot_name() == p.slot_name());
        same.max_by_key(|j| (self.moved.contains(j), self.installed[*j].pkg.cpv != p.cpv))
    }

    /// Versions of the index in the slot of `p`, best first.
    fn in_slot(&self, p: &Pkg) -> impl Iterator<Item = usize> {
        let ids = self.index.version_ids(cp_of(&p.cpv));
        ids.filter(|&i| self.index.pkgs[i].slot_name() == p.slot_name())
    }

    /// Whether planning `i` would replace a package the user holds. Kernels
    /// have a slot for each version: a new one takes the place of the best.
    fn over_held(&self, i: usize) -> Option<usize> {
        let p = &self.index.pkgs[i];
        let cp = Some(cp_of(&p.cpv)).filter(|cp| self.held.contains(*cp))?;
        self.installed_same_slot(p).or_else(|| {
            let own_slot = p.slot_name() == p.cpv().version.without_revision();
            self.old_ones(cp).filter(|_| own_slot).max_by_key(|&j| &self.installed[j].pkg.cpv().version)
        })
    }

    /// For a held package whose versions each have their own slot.
    fn newer_kernel(&self, j: usize) -> Option<&Pkg> {
        let cur = &self.installed[j].pkg;
        let i = self.index.version_ids(cp_of(&cur.cpv)).find(|&i| self.over_held(i) == Some(j))?;
        Some(&self.index.pkgs[i]).filter(|p| p.cpv().version > cur.cpv().version)
    }

    fn held_text(&self, i: usize, j: usize, parent: &str) -> String {
        let (p, old) = (&self.index.pkgs[i].cpv, &self.installed[j].pkg.cpv);
        format!("{p} (needed by {parent}) would replace {old}, which is held (yoi unhold {})", cp_of(p))
    }

    fn pick<'s>(&'s self, s: &mut State<'s>, i: usize) {
        let key = self.key(i);
        if s.planned.insert(key, i).is_some() {
            return;
        }
        s.by_cp.entry(key.0).or_default().push(i);
        s.order.push(i);
        if let Some(j) = self.installed_same_slot(&self.index.pkgs[i]) {
            s.replaced.insert(j, i);
        }
        s.todo.push_back(At::New(i));
    }

    fn look_at(&self, s: &mut State, j: usize) {
        if s.looked_at.insert(j) {
            s.todo.push_back(At::Old(j));
        }
    }

    pub fn is_provided(&self, a: &Atom) -> bool {
        self.provided.iter().any(|c| c.category == a.category && c.name == a.name && a.version_ok(&c.version))
    }

    /// The package that satisfies `a` once everything is done.
    fn have(&self, s: &State, a: &Atom, flags: &HashSet<String>) -> Option<At> {
        let cp = a.cp();
        let new = s.by_cp.get(cp.as_str()).into_iter().flatten().copied();
        new.map(At::New)
            .chain(self.old_ones(&cp).filter(|&j| s.stays(j)).map(At::Old))
            .find(|&at| self.fits(a, flags, self.pkg(at)))
    }

    fn satisfied(&self, s: &State, d: &Dep, flags: &HashSet<String>) -> bool {
        holds(d, &|a| self.is_provided(a) || self.have(s, a, flags).is_some())
    }

    /// Whether the system had `d` before the change.
    fn had(&self, d: &Dep, flags: &HashSet<String>) -> bool {
        holds(d, &|a| self.is_provided(a) || self.old_ones(&a.cp()).any(|j| self.fits(a, flags, &self.installed[j].pkg)))
    }

    /// A version of the index for `a` that nothing speaks against.
    fn candidate(&self, s: &State, a: &Atom, flags: &HashSet<String>) -> Option<usize> {
        self.index.version_ids(&a.cp()).find(|&i| {
            self.fits(a, flags, &self.index.pkgs[i])
                && !s.ruled.contains_key(&i)
                && self.over_held(i).is_none()
                && !s.planned.contains_key(&self.key(i))
        })
    }

    /// Makes sure that `at` gets `d`.
    fn need<'s>(&'s self, s: &mut State<'s>, at: At, d: &'s Dep) -> Result<(), Stop> {
        let flags = self.pkg(at).use_set();
        match d {
            Dep::Atom(a) if a.blocker != Blocker::None || self.is_provided(a) => {}
            Dep::Atom(a) => match self.have(s, a, flags) {
                Some(At::New(_)) => {}
                Some(At::Old(j)) => self.look_at(s, j),
                None => match self.candidate(s, a, flags) {
                    Some(i) => self.pick(s, i),
                    None => return self.missing(s, at, d),
                },
            },
            Dep::All(v) => {
                for d in v {
                    self.need(s, at, d)?;
                }
            }
            Dep::AnyOf(_) => s.groups.push_back((at, d)),
        }
        Ok(())
    }

    /// Takes the best alternative of a `||` group.
    fn choose<'s>(&'s self, s: &mut State<'s>, at: At, d: &'s Dep) -> Result<(), Stop> {
        let Dep::AnyOf(v) = d else { return Ok(()) };
        if matches!(at, At::Old(j) if !s.stays(j)) {
            return Ok(());
        }
        let flags = self.pkg(at).use_set();
        let best = match v.iter().find(|d| self.satisfied(s, d, flags)) {
            Some(d) => Some(d),
            None => v
                .iter()
                .filter_map(|d| Some((self.cost(s, d, flags)?, d)))
                .min_by_key(|(cost, _)| *cost)
                .map(|(_, d)| d),
        };
        match best {
            Some(d) => self.need(s, at, d),
            None => self.missing(s, at, d),
        }
    }

    /// How little an alternative is liked: conflicts with what is there,
    /// then names the system does not have. `None`: not possible.
    fn cost(&self, s: &State, d: &Dep, flags: &HashSet<String>) -> Option<(usize, usize)> {
        let add = |a: (usize, usize), b: (usize, usize)| (a.0 + b.0, a.1 + b.1);
        match d {
            Dep::Atom(a) if a.blocker != Blocker::None || self.is_provided(a) || self.have(s, a, flags).is_some() => Some((0, 0)),
            Dep::Atom(a) => {
                let i = self.candidate(s, a, flags)?;
                let cp = a.cp();
                let known = s.by_cp.contains_key(cp.as_str()) || self.installed_by_cp.contains_key(cp.as_str());
                Some((usize::from(self.clashes(s, i)), usize::from(!known)))
            }
            Dep::All(v) => v.iter().try_fold((0, 0), |sum, d| Some(add(sum, self.cost(s, d, flags)?))),
            Dep::AnyOf(v) => v.iter().filter_map(|d| self.cost(s, d, flags)).min(),
        }
    }

    fn clashes(&self, s: &State, i: usize) -> bool {
        let there = || s.order.iter().map(|&o| At::New(o)).chain((0..self.installed.len()).filter(|&j| s.stays(j)).map(At::Old));
        there().any(|at| self.blocks(At::New(i), at).is_some() || self.blocks(at, At::New(i)).is_some())
    }

    /// The blocker of `a` that `b` meets.
    fn blocks(&self, a: At, b: At) -> Option<&Atom> {
        let blockers = self.deps(a).as_ref().map_or(&[][..], |d| &d.blockers);
        let (p, q) = (self.pkg(a), self.pkg(b));
        blockers.iter().find(|x| q.cpv != p.cpv && self.fits(x, p.use_set(), q))
    }

    /// `at` lacks `d` and no package for it can be added as things are.
    fn missing<'s>(&'s self, s: &mut State<'s>, at: At, d: &Dep) -> Result<(), Stop> {
        let p = self.pkg(at);
        let mut atoms = Vec::new();
        Dep::atoms(std::slice::from_ref(d), &mut atoms);
        let (mut why, mut in_the_way, mut known) = (None, Vec::new(), false);
        for a in atoms.iter().filter(|a| a.blocker == Blocker::None) {
            let fits = |p: &Pkg| self.fits(a, self.pkg(at).use_set(), p);
            known |= self.index.contains_cp(&a.cp());
            for i in self.index.version_ids(&a.cp()).filter(|&i| fits(&self.index.pkgs[i])) {
                if let Some(r) = s.ruled.get(&i) {
                    why.get_or_insert_with(|| r.clone());
                } else if let Some(j) = self.over_held(i) {
                    why.get_or_insert_with(|| self.held_text(i, j, &p.cpv));
                } else {
                    in_the_way.extend(s.planned.get(&self.key(i)));
                }
            }
            in_the_way.extend(self.old_ones(&a.cp()).filter(|&j| fits(&self.installed[j].pkg)).filter_map(|j| s.cause(j)));
        }
        let what = show(d);
        if let At::Old(j) = at {
            return self.mend(s, j, d, why);
        }
        let At::New(i) = at else { unreachable!() };
        if in_the_way.is_empty() {
            let why = why.unwrap_or_else(|| {
                let end = if known { "no version or USE combination in the repository matches" } else { "not in the repository" };
                format!("{what} (needed by {}): {end}", p.cpv)
            });
            s.impossible.insert(i, why);
            return Ok(());
        }
        let mut choices: Vec<(usize, String)> = in_the_way
            .iter()
            .map(|&o| (o, format!("{} is not possible with {}, which needs {what}", self.index.pkgs[o].cpv, p.cpv)))
            .collect();
        choices.push((i, format!("{what} (needed by {}) is not possible with {}", p.cpv, self.index.pkgs[in_the_way[0]].cpv)));
        Err(self.one_of(s, choices))
    }

    /// An installed package that stays lacks `d`: its newer build, or an end
    /// to what takes `d` away. If it lacked it before, only a note.
    fn mend<'s>(&'s self, s: &mut State<'s>, j: usize, d: &Dep, why: Option<String>) -> Result<(), Stop> {
        let p = &self.installed[j].pkg;
        if let Some(i) = self.newer_build(s, j) {
            self.pick(s, i);
            return Ok(());
        }
        if !self.had(d, p.use_set()) {
            let end = why.unwrap_or_else(|| "not in the repository".into());
            s.notes.insert(format!("the installed {} lacks {}: {end}", p.cpv, show(d)));
            return Ok(());
        }
        let mut atoms = Vec::new();
        Dep::atoms(std::slice::from_ref(d), &mut atoms);
        let mut choices: Vec<(usize, String)> = Vec::new();
        for a in atoms {
            for k in self.old_ones(&a.cp()).filter(|&k| self.fits(a, p.use_set(), &self.installed[k].pkg)) {
                let Some(o) = s.cause(k) else { continue };
                let new = &self.index.pkgs[o].cpv;
                choices.push((o, match s.gone.contains_key(&k) {
                    true => format!("{new} blocks the installed {}, which {} needs", self.installed[k].pkg.cpv, p.cpv),
                    false => format!("{new} would break the installed {}, which needs {}", p.cpv, show(d)),
                }));
            }
        }
        if !self.in_slot(p).any(|i| self.index.pkgs[i].newer_than(p) && self.over_held(i).is_none()) {
            self.culprits.borrow_mut().extend(choices.iter().map(|c| (c.0, j)));
        }
        Err(self.one_of(s, choices))
    }

    /// The update of an installed package, when it can be planned.
    fn newer_build(&self, s: &State, j: usize) -> Option<usize> {
        let old = &self.installed[j].pkg;
        self.in_slot(old).find(|i| {
            !s.ruled.contains_key(i) && self.index.pkgs[*i].newer_than(old) && self.over_held(*i).is_none()
                && !s.planned.contains_key(&self.key(*i))
        })
    }

    /// One of these packages has to go: rather not one that what the user
    /// asked for cannot do without, and never what the user asked for.
    fn one_of(&self, s: &State, mut choices: Vec<(usize, String)>) -> Stop {
        let why = choices[0].1.clone();
        let mut seen = HashSet::new();
        choices.retain(|(i, _)| !self.targets.contains(i) && seen.insert(*i));
        if choices.is_empty() {
            return Stop::Fail(vec![why]);
        }
        let certain = self.certain(s);
        choices.sort_by_key(|(i, _)| certain.contains(i));
        Stop::OneOf(choices)
    }

    /// The targets and what they need without any choice.
    fn certain(&self, s: &State) -> HashSet<usize> {
        let mut seen: HashSet<usize> = self.targets.iter().copied().collect();
        let mut todo = self.targets.clone();
        while let Some(i) = todo.pop() {
            let Ok(deps) = self.deps(At::New(i)) else { continue };
            let mut plain: Vec<&Dep> = deps.all().collect();
            while let Some(d) = plain.pop() {
                match d {
                    Dep::All(v) => plain.extend(v),
                    Dep::Atom(a) if a.blocker == Blocker::None => {
                        if let Some(At::New(k)) = self.have(s, a, self.index.pkgs[i].use_set())
                            && seen.insert(k) {
                                todo.push(k);
                            }
                    }
                    _ => {}
                }
            }
        }
        seen
    }

    fn users(&self) -> &HashMap<String, Vec<usize>> {
        self.users.get_or_init(|| {
            let mut out: HashMap<String, Vec<usize>> = HashMap::new();
            for j in 0..self.installed.len() {
                let Ok(deps) = self.deps(At::Old(j)) else { continue };
                let mut atoms = Vec::new();
                Dep::atoms(&deps.first, &mut atoms);
                Dep::atoms(&deps.post, &mut atoms);
                for a in atoms {
                    out.entry(a.cp()).or_default().push(j);
                }
            }
            out
        })
    }

    /// Everything wanted is planned: does the result hold together? True if
    /// something had to be added.
    fn check<'s>(&'s self, s: &mut State<'s>) -> Result<bool, Stop> {
        let mut more = false;
        for i in s.order.clone() {
            let Ok(deps) = self.deps(At::New(i)) else { continue };
            for d in deps.all() {
                if !self.satisfied(s, d, self.index.pkgs[i].use_set()) {
                    more = true;
                    self.need(s, At::New(i), d)?;
                }
            }
        }
        // Installed packages that stay and use something that changes.
        let changed = s.replaced.keys().chain(s.gone.keys()).map(|&j| cp_of(&self.installed[j].pkg.cpv));
        let users: BTreeSet<usize> = changed.filter_map(|cp| self.users().get(cp)).flatten().copied().collect();
        for j in users {
            let flags = self.installed[j].pkg.use_set();
            let Ok(deps) = self.deps(At::Old(j)) else { continue };
            for d in deps.all() {
                if s.stays(j) && !self.satisfied(s, d, flags) && self.had(d, flags) {
                    more = true;
                    self.need(s, At::Old(j), d)?;
                }
            }
        }
        if more {
            return Ok(true);
        }
        self.check_blockers(s)
    }

    fn check_blockers<'s>(&'s self, s: &mut State<'s>) -> Result<bool, Stop> {
        let cpv = |at: At| self.pkg(at).cpv.as_str();
        let has_blockers = |at: At| self.deps(at).as_ref().is_ok_and(|d| !d.blockers.is_empty());
        let old: Vec<usize> = (0..self.installed.len()).filter(|&j| s.stays(j)).collect();
        for i in s.order.clone().into_iter().filter(|&i| has_blockers(At::New(i))) {
            let new = At::New(i);
            if let Some(&o) = s.order.iter().find(|&&o| self.blocks(new, At::New(o)).is_some()) {
                let why = format!("{} blocks {}: only one of them can be installed", cpv(new), cpv(At::New(o)));
                return Err(self.one_of(s, vec![(o, why.clone()), (i, why)]));
            }
            for &j in &old {
                let Some(b) = self.blocks(new, At::Old(j)) else { continue };
                let p = &self.installed[j].pkg;
                if let Some(k) = self.newer_build(s, j).filter(|&k| self.blocks(new, At::New(k)).is_none()) {
                    self.pick(s, k);
                    return Ok(true);
                }
                let mut asked = self.roots.iter().filter(|a| a.matches(&p.candidate()));
                if self.held.contains(cp_of(&p.cpv)) || asked.any(|a| !self.other_than(s, a, j)) {
                    let why = format!("{} blocks the installed {}: remove it first (yoi remove {})", cpv(new), p.cpv, cp_of(&p.cpv));
                    return Err(self.one_of(s, vec![(i, why)]));
                }
                s.gone.insert(j, (i, b.blocker == Blocker::Strong));
                return Ok(true);
            }
        }
        for j in old.into_iter().filter(|&j| has_blockers(At::Old(j))) {
            let Some(&i) = s.order.iter().find(|&&i| self.blocks(At::Old(j), At::New(i)).is_some()) else { continue };
            if let Some(k) = self.newer_build(s, j) {
                self.pick(s, k);
                return Ok(true);
            }
            let old = cpv(At::Old(j));
            let why = format!("the installed {old} blocks {}: remove it first (yoi remove {})", cpv(At::New(i)), cp_of(old));
            return Err(self.one_of(s, vec![(i, why)]));
        }
        Ok(false)
    }

    /// Whether something else than the installed `j` answers `a` in the end.
    fn other_than(&self, s: &State, a: &Atom, j: usize) -> bool {
        let cp = a.cp();
        let new = s.by_cp.get(cp.as_str()).into_iter().flatten().map(|&i| &self.index.pkgs[i]);
        let old = self.old_ones(&cp).filter(|&k| k != j && s.stays(k)).map(|k| &self.installed[k].pkg);
        new.chain(old).any(|p| a.matches(&p.candidate()))
    }

    /// The planned packages, each after what it needs, also by way of
    /// installed packages.
    fn ordered(&self, s: &State) -> Vec<usize> {
        fn visit(r: &Resolver, s: &State, at: At, seen: &mut HashSet<At>, out: &mut Vec<usize>) {
            if !seen.insert(at) {
                return;
            }
            let Ok(deps) = r.deps(at) else { return };
            for (now, list) in [(false, &deps.first), (true, &deps.post)] {
                if let (true, At::New(i)) = (now, at) {
                    out.push(i);
                }
                let mut atoms = Vec::new();
                Dep::atoms(list, &mut atoms);
                for a in atoms.iter().filter(|a| a.blocker == Blocker::None) {
                    let cp = a.cp();
                    let new = s.by_cp.get(cp.as_str()).into_iter().flatten().map(|&k| At::New(k));
                    let old = r.old_ones(&cp).filter(|j| s.looked_at.contains(j) && s.stays(*j)).map(At::Old);
                    for to in new.chain(old).collect::<Vec<_>>() {
                        if r.fits(a, r.pkg(at).use_set(), r.pkg(to)) {
                            visit(r, s, to, seen, out);
                        }
                    }
                }
            }
        }
        let (mut seen, mut out) = (HashSet::new(), Vec::new());
        for &i in &s.order {
            visit(self, s, At::New(i), &mut seen, &mut out);
        }
        out
    }

    fn finish(&self, s: State, mut plan: Plan) -> Plan {
        plan.steps = self
            .ordered(&s)
            .into_iter()
            .map(|i| Step {
                pkg: i,
                replaces: self.installed_same_slot(&self.index.pkgs[i]),
                removes: s.gone.iter().filter(|(_, g)| g.0 == i).map(|(&j, g)| (j, g.1)).collect(),
            })
            .collect();
        plan.warnings.extend(s.notes);
        plan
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

fn by_cp(installed: &[Installed]) -> HashMap<&str, Vec<usize>> {
    let mut out: HashMap<&str, Vec<usize>> = HashMap::new();
    for (j, i) in installed.iter().enumerate() {
        out.entry(cp_of(&i.pkg.cpv)).or_default().push(j);
    }
    out
}

/// What stops working when the packages at `gone` leave: (installed package,
/// what it had and loses).
pub fn broken_without(installed: &[Installed], gone: &HashSet<usize>) -> Vec<(String, String)> {
    let by_cp = by_cp(installed);
    let mut out = Vec::new();
    for (_, user) in installed.iter().enumerate().filter(|(j, _)| !gone.contains(j)) {
        let Ok(deps) = deps_of(&user.pkg) else { continue };
        let flags = user.pkg.use_set();
        for d in &deps {
            let sat = |after: bool| {
                holds(d, &|a| {
                    by_cp.get(a.cp().as_str()).into_iter().flatten().any(|k| {
                        let p = &installed[*k].pkg;
                        !(after && gone.contains(k)) && a.matches(&p.candidate()) && a.use_ok(flags, &p.candidate())
                    })
                })
            };
            if !sat(true) && sat(false) {
                out.push((user.pkg.cpv.clone(), show(d)));
            }
        }
    }
    let libs = libs_lost(installed, &|j| gone.contains(&j)).into_iter().map(|(j, lib, _)| (installed[j].pkg.cpv.clone(), lib));
    let known: HashSet<String> = out.iter().map(|(user, _)| user.clone()).collect();
    out.extend(libs.filter(|(user, _)| !known.contains(user)));
    out
}

/// Libraries that packages which stay are linked to and that only packages
/// which go have, declared or not: (user, library, its package).
pub fn libs_lost(installed: &[Installed], goes: &dyn Fn(usize) -> bool) -> Vec<(usize, String, usize)> {
    let mut theirs: HashMap<String, usize> = HashMap::new();
    for j in (0..installed.len()).filter(|&j| goes(j)) {
        theirs.extend(installed[j].libs("PROVIDES").into_iter().map(|l| (l, j)));
    }
    let stay = || (0..installed.len()).filter(|&j| !goes(j));
    if !theirs.is_empty() {
        for j in stay() {
            for l in installed[j].libs("PROVIDES") {
                theirs.remove(&l);
            }
        }
    }
    if theirs.is_empty() {
        return Vec::new();
    }
    let mut out = Vec::new();
    for j in stay() {
        for l in installed[j].libs("REQUIRES") {
            if let Some(&k) = theirs.get(&l) {
                out.push((j, l.rsplit(':').next().unwrap_or(&l).to_string(), k));
            }
        }
    }
    out.sort();
    out
}

/// The installed packages at `start` and all they need, directly or not.
/// Every installed member of a `||` group counts as needed, and every
/// version of a package when none is the one asked for.
pub fn reach(installed: &[Installed], start: impl IntoIterator<Item = usize>) -> Result<HashSet<usize>, String> {
    walk(installed, start, false)
}

/// [`reach`]; with `thrifty`, a `||` group that something needed already
/// answers brings nothing more: KDE is there, so libnotify does not need Cinnamon.
fn walk(installed: &[Installed], start: impl IntoIterator<Item = usize>, thrifty: bool) -> Result<HashSet<usize>, String> {
    let by_cp = by_cp(installed);
    let mut todo: Vec<usize> = start.into_iter().collect();
    let mut seen: HashSet<usize> = todo.iter().copied().collect();
    let mut groups: Vec<(&str, Dep)> = Vec::new();
    loop {
        let deps = if let Some(j) = todo.pop() {
            let p = &installed[j].pkg;
            let mut deps = deps_of(p).map_err(|e| format!("{}: {e}", p.cpv))?;
            if thrifty {
                let (one, group): (Vec<Dep>, Vec<Dep>) = deps.into_iter().partition(|d| matches!(d, Dep::Atom(_)));
                groups.extend(group.into_iter().map(|d| (p.cpv.as_str(), d)));
                deps = one;
            }
            deps
        } else {
            // All that is needed for sure is known; one group at a time.
            groups.retain(|(_, d)| {
                !holds(d, &|a| {
                    let mut all = by_cp.get(a.cp().as_str()).into_iter().flatten();
                    all.any(|k| seen.contains(k) && a.matches(&installed[*k].pkg.candidate()))
                })
            });
            groups.sort_by(|a, b| b.0.cmp(a.0)); // the same answer every time
            match groups.pop() {
                Some((_, d)) => vec![d],
                None => return Ok(seen),
            }
        };
        for d in deps {
            let versions = |a: &Atom| by_cp.get(a.cp().as_str()).into_iter().flatten().copied();
            let fits = |a: &Atom, k: usize| a.matches(&installed[k].pkg.candidate());
            let met = holds(&d, &|a| versions(a).any(|k| fits(a, k)));
            let mut atoms = Vec::new();
            Dep::atoms(std::slice::from_ref(&d), &mut atoms);
            for a in atoms.into_iter().filter(|a| a.blocker == Blocker::None) {
                todo.extend(versions(a).filter(|&k| (!met || fits(a, k)) && seen.insert(k)));
            }
        }
    }
}

/// [`reach`], and the libraries that the programs which stay are linked to
/// without saying so, as `emerge --depclean` does. `fixed` go in any case.
pub fn needed(installed: &[Installed], mut keep: HashSet<usize>, fixed: &BTreeSet<usize>) -> Result<HashSet<usize>, String> {
    loop {
        let needed = walk(installed, keep.iter().copied(), true)?;
        let lost = libs_lost(installed, &|j| fixed.contains(&j) || !needed.contains(&j));
        let before = keep.len();
        keep.extend(lost.into_iter().map(|(_, _, k)| k).filter(|k| !fixed.contains(k)));
        if keep.len() == before {
            return Ok(needed);
        }
    }
}

/// `list` with every package before those it needs: the order to remove in.
pub fn users_first(installed: &[Installed], list: &BTreeSet<usize>) -> Vec<usize> {
    fn visit(installed: &[Installed], list: &BTreeSet<usize>, j: usize, seen: &mut HashSet<usize>, out: &mut Vec<usize>) {
        if !seen.insert(j) {
            return;
        }
        let deps = deps_of(&installed[j].pkg).unwrap_or_default();
        let mut atoms = Vec::new();
        Dep::atoms(&deps, &mut atoms);
        for a in atoms.iter().filter(|a| a.blocker == Blocker::None) {
            for &k in list.iter().filter(|&&k| a.matches(&installed[k].pkg.candidate())) {
                visit(installed, list, k, seen, out);
            }
        }
        out.push(j);
    }
    let (mut seen, mut out) = (HashSet::new(), Vec::new());
    for &j in list {
        visit(installed, list, j, &mut seen, &mut out);
    }
    out.reverse();
    out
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
        assert_eq!(plan.steps, [Step { pkg: 0, replaces: Some(0), removes: vec![] }]);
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
        // The user asked for dev-libs/b: not removed behind his back.
        let inst = installed(&[("dev-libs/b-1", "0")]);
        let mut r = Resolver::new(&idx, &inst);
        r.roots = atoms(&["dev-libs/b"]);
        let err = r.install(&atoms(&["app-misc/blk"])).unwrap_err();
        assert!(err[0].contains("blocks the installed dev-libs/b-1: remove it first"), "{err:?}");
        let mut inst = installed(&[("app-misc/blk-1", "0")]);
        inst[0].pkg.rdepend = "!dev-libs/b".into();
        let err = Resolver::new(&idx, &inst).install(&atoms(&["dev-libs/b"])).unwrap_err();
        assert!(err[0].contains("the installed app-misc/blk-1 blocks dev-libs/b-1: remove it first (yoi remove app-misc/blk)"), "{err:?}");
        let err = Resolver::new(&idx, &[]).install(&atoms(&["app-misc/blk", "dev-libs/b"])).unwrap_err();
        assert!(err[0].contains("app-misc/blk-1 blocks dev-libs/b-1: only one of them"), "{err:?}");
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
        let idx = index(&[("app-text/foo-1", "0", ""), ("app-misc/foo-1", "0", ""), ("dev-libs/bar-1", "0", "")]);
        let r = Resolver::new(&idx, &[]);
        assert_eq!(r.target_atom("bar").unwrap().cp(), "dev-libs/bar");
        assert!(r.target_atom("foo").unwrap_err().contains("ambiguous"));
        assert!(r.target_atom("zzz").is_err());
        assert!(r.target_atom("dev-libs/zzz").is_err());
    }

    /// `cpv[:slot]` and its dependencies; `BUILD_TIME` after `@`, PDEPEND
    /// after `;`.
    fn pkgs(list: &[(&str, &str)]) -> Vec<Pkg> {
        list.iter()
            .map(|(name, deps)| {
                let (name, time) = name.split_once('@').unwrap_or((name, "1"));
                let (cpv, slot) = name.split_once(':').unwrap_or((name, "0"));
                let (rdepend, pdepend) = deps.split_once(';').unwrap_or((deps, ""));
                let mut p = Pkg::default();
                for (k, v) in [("CPV", cpv), ("SLOT", slot), ("RDEPEND", rdepend), ("PDEPEND", pdepend), ("BUILD_TIME", time)] {
                    p.set(k, v);
                }
                p
            })
            .collect()
    }

    fn repo(list: &[(&str, &str)]) -> Index {
        Index::from_parts(Vec::new(), pkgs(list))
    }

    fn system(list: &[(&str, &str)]) -> Vec<Installed> {
        pkgs(list).into_iter().map(|pkg| Installed { pkg, dir: Default::default() }).collect()
    }

    /// What is installed and, after `-`, what is uninstalled, in order.
    fn done(idx: &Index, inst: &[Installed], plan: &Plan) -> Vec<String> {
        let mut out = Vec::new();
        for s in &plan.steps {
            out.push(idx.pkgs[s.pkg].cpv.clone());
            out.extend(s.removes.iter().map(|r| format!("-{}", inst[r.0].pkg.cpv)));
        }
        out
    }

    fn install(idx: &Index, inst: &[Installed], words: &[&str]) -> Result<Vec<String>, String> {
        let plan = Resolver::new(idx, inst).install(&atoms(words)).map_err(|e| e.join("; "))?;
        Ok(done(idx, inst, &plan))
    }

    fn update(idx: &Index, inst: &[Installed], roots: &[&str]) -> (Vec<String>, String) {
        let mut r = Resolver::new(idx, inst);
        r.roots = atoms(roots);
        let plan = r.update_all().unwrap();
        (done(idx, inst, &plan), plan.warnings.join("; "))
    }

    #[test]
    fn a_new_library_brings_its_rebuilt_users() {
        let inst = system(&[("a/icu-78:0/78", ""), ("a/gspell-1", "a/icu:0/78="), ("a/tool-1", "a/icu")]);
        let idx = repo(&[("a/icu-79:0/79", ""), ("a/gspell-1@2", "a/icu:0/79="), ("a/pg-1", "a/icu:0/79=")]);
        assert_eq!(install(&idx, &inst, &["a/icu"]).unwrap(), ["a/icu-79", "a/gspell-1"]);
        assert_eq!(install(&idx, &inst, &["a/pg"]).unwrap(), ["a/icu-79", "a/pg-1", "a/gspell-1"]);
        assert_eq!(update(&idx, &inst, &[]).0, ["a/icu-79", "a/gspell-1"]);

        // Half published: gspell is still the old build.
        let idx = repo(&[("a/icu-79:0/79", ""), ("a/gspell-1", "a/icu:0/78="), ("a/tool-2", "")]);
        let err = install(&idx, &inst, &["a/icu"]).unwrap_err();
        assert!(err.contains("a/icu-79 would break the installed a/gspell-1, which needs a/icu:0/78"), "{err}");
        let (steps, notes) = update(&idx, &inst, &[]);
        assert_eq!(steps, ["a/tool-2"]);
        assert!(notes.contains("a/icu-79 is left out: a/icu-79 would break the installed a/gspell-1"), "{notes}");
    }

    #[test]
    fn a_later_build_is_an_update_only_when_something_changed() {
        let inst = system(&[("a/foo-1@5", "")]);
        assert_eq!(update(&repo(&[("a/foo-1@6", "a/bar"), ("a/bar-1", "")]), &inst, &[]).0, ["a/bar-1", "a/foo-1"]);
        let mut idx = pkgs(&[("a/foo-1@6", "")]);
        idx[0].set("REQUIRES", "x86_64: libnew.so.2");
        assert_eq!(update(&Index::from_parts(Vec::new(), idx), &inst, &[]).0, ["a/foo-1"]);
        let idx = repo(&[("a/foo-1@6", "")]);
        assert!(update(&idx, &inst, &[]).0.is_empty());
        let mut all = Resolver::new(&idx, &inst);
        all.reinstall = true;
        assert_eq!(done(&idx, &inst, &all.update_all().unwrap()), ["a/foo-1"]);
        assert!(update(&repo(&[("a/foo-1@5", "")]), &inst, &[]).0.is_empty());
        assert!(update(&repo(&[("a/foo-1@4", "")]), &inst, &[]).0.is_empty());
    }

    #[test]
    fn what_was_asked_for_moves_to_a_new_slot() {
        let inst = system(&[("a/rust-1:1", ""), ("a/wine-1:1", ""), ("a/py-1:1", "")]);
        let idx = repo(&[("a/rust-2:2", ""), ("a/rust-1:1", ""), ("a/wine-2:2", ""), ("a/py-2:2", "")]);
        assert_eq!(update(&idx, &inst, &["a/rust", "a/wine:1"]).0, ["a/rust-2"]);
        let idx = repo(&[("a/foo-3", ""), ("a/foo-2", "")]);
        assert_eq!(update(&idx, &system(&[("a/foo-1", "")]), &["<a/foo-3"]).0, ["a/foo-3"]);
    }

    #[test]
    fn choices_wait_for_what_is_certain() {
        // b-real is needed anyway and blocks b-bin, the first alternative.
        let list = [
            ("a/one-1", "|| ( a/b-bin a/b-real )"),
            ("a/two-1", "a/b-real"),
            ("a/b-bin-1", "!a/b-real"),
            ("a/b-real-1", "!a/b-bin"),
        ];
        let idx = repo(&list);
        assert_eq!(install(&idx, &[], &["a/one", "a/two"]).unwrap(), ["a/b-real-1", "a/one-1", "a/two-1"]);
        assert_eq!(install(&idx, &[], &["a/two", "a/one"]).unwrap(), ["a/b-real-1", "a/two-1", "a/one-1"]);
        // A choice that turns out to be impossible is taken back.
        let idx = repo(&[("a/one-1", "|| ( a/x a/y )"), ("a/x-1", "a/z"), ("a/z-1", "a/missing"), ("a/y-1", "")]);
        assert_eq!(install(&idx, &[], &["a/one"]).unwrap(), ["a/y-1", "a/one-1"]);
    }

    #[test]
    fn a_blocked_package_nobody_needs_any_more_goes() {
        let inst = system(&[("a/foo-1", ""), ("a/a-1", "a/foo"), ("a/other-1", "")]);
        let list = [("a/foo-ng-2", "!a/foo"), ("a/a-2", "a/foo-ng"), ("a/other-2", ""), ("a/foo-1", "")];
        let idx = repo(&list);
        assert_eq!(update(&idx, &inst, &["a/a"]).0, ["a/foo-ng-2", "-a/foo-1", "a/a-2", "a/other-2"]);
        // Asked for by the user: it stays, and only a-2 waits.
        let (steps, notes) = update(&idx, &inst, &["a/a", "a/foo"]);
        assert_eq!(steps, ["a/other-2"]);
        assert!(notes.contains("a/a-2 is left out: a/foo-ng-2 blocks the installed a/foo-1"), "{notes}");
        // Still needed by something that stays.
        let inst = system(&[("a/foo-1", ""), ("a/user-1", "a/foo")]);
        let err = install(&idx, &inst, &["a/foo-ng"]).unwrap_err();
        assert!(err.contains("a/foo-ng-2 blocks the installed a/foo-1, which a/user-1 needs"), "{err}");
    }

    #[test]
    fn an_interrupted_update_is_done_again() {
        let update = |list: &[(&str, &str)], inst: &[(&str, &str)], hold: &str| {
            let (idx, inst) = (repo(list), system(inst));
            let mut r = Resolver::new(&idx, &inst);
            r.held.insert(hold.into());
            r.unfinished = ["a/lib-2", "a/app-2", "a/gone-2"].map(String::from).into();
            let plan = r.update_all().unwrap();
            (done(&idx, &inst, &plan), plan.warnings.join("; "))
        };
        // Only what is installed, each once, a newer one instead.
        let inst = [("a/app-2", "a/lib"), ("a/lib-2", ""), ("a/other-1", "")];
        let (steps, notes) = update(&[("a/app-3", "a/lib"), ("a/lib-2", ""), ("a/other-1", ""), ("a/gone-2", "")], &inst, "a/lib");
        assert_eq!((steps, notes.as_str()), (vec!["a/lib-2".to_string(), "a/app-3".into()], ""));
        // The newer one does not fit, or this one is gone: the others go on.
        let (steps, notes) = update(&[("a/app-3", "a/nowhere"), ("a/app-2", "a/lib"), ("a/lib-1", ""), ("a/other-1", "")], &inst, "");
        assert_eq!(steps, ["a/app-2"]);
        assert!(notes.contains("a/lib-2 is not installed again: this version is no longer in the repository"), "{notes}");
        // Asked for by name, held at this very version.
        let (idx, inst) = (repo(&[("a/lib-2", ""), ("a/new-1", "")]), system(&[("a/lib-2", "")]));
        let mut r = Resolver::new(&idx, &inst);
        r.held.insert("a/lib".into());
        r.unfinished.insert("a/lib-2".into());
        assert_eq!(names(&idx, &r.install(&atoms(&["a/lib", "a/new"])).unwrap()), ["a/lib-2", "a/new-1"]);
    }

    #[test]
    fn dependencies_an_interrupted_install_left_out_are_added() {
        let idx = repo(&[("a/pw-1", ";a/plumber"), ("a/plumber-1", ""), ("a/fox-1", "a/pw")]);
        let inst = system(&[("a/pw-1", ";a/plumber")]);
        assert_eq!(install(&idx, &inst, &["a/pw"]).unwrap(), ["a/plumber-1"]);
        assert_eq!(install(&idx, &inst, &["a/fox"]).unwrap(), ["a/plumber-1", "a/fox-1"]);
        assert_eq!(update(&idx, &inst, &[]).0, ["a/plumber-1"]);
        // Never there and not to be had: a note, not an error.
        let (steps, notes) = update(&repo(&[("a/pw-1", "")]), &system(&[("a/pw-1", "a/gone")]), &[]);
        assert!(steps.is_empty() && notes.contains("the installed a/pw-1 lacks a/gone"), "{notes}");
    }

    #[test]
    fn new_packages_must_fit_together() {
        let inst = system(&[("a/icu-78:0/78", "")]);
        let idx = repo(&[("a/icu-79:0/79", ""), ("a/gspell-1", "a/icu:0/78="), ("a/pg-1", "a/icu:0/79=")]);
        let err = install(&idx, &inst, &["a/gspell", "a/pg"]).unwrap_err();
        assert!(err.contains("a/icu:0/78") && err.contains("a/gspell-1"), "{err}");
        assert_eq!(install(&idx, &inst, &["a/gspell"]).unwrap(), ["a/gspell-1"]);
    }

    #[test]
    fn a_held_package_does_not_stop_the_others() {
        let inst = system(&[("a/lib-1", ""), ("a/a-1", "=a/lib-1"), ("a/b-1", ""), ("a/kept-1", "=a/lib-1")]);
        let idx = repo(&[("a/lib-2", ""), ("a/a-2", "=a/lib-2"), ("a/b-2", ""), ("a/kept-2", "=a/lib-2")]);
        let mut r = Resolver::new(&idx, &inst);
        r.held.insert("a/kept".into());
        let plan = r.update_all().unwrap();
        assert_eq!(done(&idx, &inst, &plan), ["a/b-2"]);
        let notes = plan.warnings.join("; ");
        for n in ["a/kept-1 is held; 2 is available", "a/lib-2 is left out: ", "a/a-2 is left out: "] {
            assert!(notes.contains(n), "{notes}");
        }
        let mut r = Resolver::new(&idx, &inst);
        r.held.insert("a/lib".into());
        assert_eq!(done(&idx, &inst, &r.update_all().unwrap()), ["a/b-2"]);
    }

    #[test]
    fn a_held_package_lets_other_slots_in() {
        let idx = index(&[("a/py-3.2", "3", ""), ("a/py-4.1", "4", ""), ("a/app-1", "0", "a/py:4")]);
        let inst = system(&[("a/py-3.1", "")]);
        let mut r = Resolver::new(&idx, &inst);
        r.held.insert("a/py".into());
        assert_eq!(names(&idx, &r.install(&atoms(&["a/app"])).unwrap()), ["a/py-4.1", "a/app-1"]);
    }

    #[test]
    fn package_provided_counts_as_installed() {
        let idx = repo(&[("a/top-1", "a/mine >=a/old-2"), ("a/old-2", "")]);
        let mut r = Resolver::new(&idx, &[]);
        r.provided = vec![Cpv::parse("a/mine-3").unwrap(), Cpv::parse("a/old-1").unwrap()];
        let plan = r.install(&atoms(&["a/top"])).unwrap();
        assert_eq!(names(&idx, &plan), ["a/old-2", "a/top-1"]);
    }

    #[test]
    fn needed_packages_and_the_order_to_remove() {
        // The user's dependency is on another sub-slot: nobody can tell which
        // version it uses.
        let inst = system(&[("a/icu-78:0/79", ""), ("a/user-1", "a/icu:0/78="), ("a/x-1", ""), ("a/w-1", "a/x")]);
        let mut need: Vec<usize> = needed(&inst, HashSet::from([1]), &BTreeSet::new()).unwrap().into_iter().collect();
        need.sort();
        assert_eq!(need, [0, 1]);
        assert_eq!(users_first(&inst, &BTreeSet::from([0, 1, 2, 3])), [3, 2, 1, 0]);
    }

    #[test]
    fn a_group_that_is_answered_keeps_nothing_else() {
        let inst = system(&[("a/cinnamon-1", "a/muffin"), ("a/muffin-1", ""), ("a/kde-1", ""), ("a/notify-1", "|| ( a/cinnamon a/kde )")]);
        let need = |start: &[usize]| {
            let mut n: Vec<usize> = needed(&inst, start.iter().copied().collect(), &BTreeSet::new()).unwrap().into_iter().collect();
            n.sort();
            n
        };
        assert_eq!(need(&[2, 3]), [2, 3]);
        assert_eq!(need(&[3]), [0, 1, 2, 3], "nobody can tell which one it uses");
    }

    #[test]
    fn a_library_used_without_saying_so_is_needed() {
        let dir = std::env::temp_dir().join(format!("yoi2-libs-{}", std::process::id()));
        let mut inst = system(&[("a/lowdown-1", ""), ("a/libmd-1", "")]);
        for (p, file) in inst.iter_mut().zip(["REQUIRES", "PROVIDES"]) {
            p.dir = dir.join(&p.pkg.cpv);
            std::fs::create_dir_all(&p.dir).unwrap();
            std::fs::write(p.dir.join(file), "x86_64: libmd.so.0\n").unwrap();
        }
        let need = needed(&inst, HashSet::from([0]), &BTreeSet::new()).unwrap();
        let broken = broken_without(&inst, &HashSet::from([1]));
        std::fs::remove_dir_all(dir).unwrap();
        assert!(need.contains(&1));
        assert_eq!(broken, [("a/lowdown-1".to_string(), "libmd.so.0".to_string())]);
    }
}
