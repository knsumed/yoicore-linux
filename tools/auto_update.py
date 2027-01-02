#!/usr/bin/env python3
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""New versions without a human (architecture C157, .github/workflows/auto-update.yml).

plan     takes the newer versions of the watch report, merges each new recipe
         with our changes, and writes what to build: plan.json, changes.patch.
harvest  of the binpkgs of one build job, keeps those that are new.
gate     puts the harvests together and refuses every update that was not
         built, or after which a published package could not be installed or
         would miss a library.
finish   on the main branch of now: applies what passed, notes the rest in
         maintenance/held.tsv, and leaves the binpkgs to publish.

What the robot must leave alone is in maintenance/by-hand.txt.  An update that
failed waits in maintenance/held.tsv (package, version, until when, why); a
newer version is tried at once.
"""

from __future__ import annotations

import argparse
import collections
import datetime
import fnmatch
import functools
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import urllib.error
import urllib.request
from pathlib import Path

import binhost_links
import import_gentoo as ig
import watch
from binhost_shards import blocks, field, key, needs

TOP = Path(__file__).resolve().parent.parent
REPO = TOP / "repo/yoicore"
HELD = TOP / "maintenance/held.tsv"
BY_HAND = TOP / "maintenance/by-hand.txt"
MIRROR = "https://raw.githubusercontent.com/gentoo-mirror"
WAIT = 14  # days before the same version is tried again
REBUILDS = 120  # more packages than that to build again: a human decides
NO_FAULT = "its build machine has not answered yet"
IMPORTED = 10  # new dependencies of one update
FAMILIES = ("kde-plasma", "kde-frameworks", "kde-apps")  # released, and to be updated, as a whole


class Refused(Exception):
    pass


class Needs(Refused):
    """It needs a newer version of a package that is there."""

    def __init__(self, package: str, why: str):
        super().__init__(why)
        self.package = package


def cp_of(cpv: str) -> str:
    return re.sub(binhost_links.VERSION + "$", "", cpv)


def package_of(atom: str) -> str:
    return cp_of(re.split(r"[:\[]", atom.lstrip("<>=~"))[0])


@functools.lru_cache(maxsize=None)
def download(url: str) -> bytes | None:
    try:
        with urllib.request.urlopen(url, timeout=60) as r:
            return r.read()
    except urllib.error.HTTPError as e:
        if e.code == 404:
            return None
        raise


def sh(*command: str, **options) -> str:
    return subprocess.run(command, check=True, capture_output=True, text=True, cwd=TOP, **options).stdout


# --- what there is to do ---

def wanted(report: str) -> list[tuple[str, str, str]]:
    """(package, our version, new version) of the watch report, urgent ones first."""
    out = []
    for section in re.split(r"^## ", report, flags=re.M)[1:]:
        if section.startswith(("Urgent", "Newer version upstream")):
            out += re.findall(r"^- ([^/\s]+/\S+) (\d\S*): (\d\S*)$", section, flags=re.M)
    return list(dict.fromkeys(out))


def by_hand(cp: str, new: str, rules: str) -> bool:
    for line in rules.splitlines():
        package, *versions = line.partition("#")[0].split() or [""]
        if package and fnmatch.fnmatchcase(cp, package):
            return not any(fnmatch.fnmatchcase(new, v) for v in versions)
    return False


def read_held(text: str) -> dict[tuple[str, str], tuple[str, str]]:
    """{(package, version): (until, why)}"""
    rows = (line.split("\t") for line in text.splitlines() if line and line[0] != "#")
    return {(r[0], r[1]): (r[2], r[3]) for r in rows}


def grouped(todo: list[tuple[str, str, str]]) -> list[list[tuple[str, str, str]]]:
    """Packages that only go together: a KDE release, the kernel and its virtual."""
    groups: dict[object, list] = {}
    for cp, old, new in todo:
        if cp == "virtual/dist-kernel":
            continue
        category, name = cp.split("/")
        versions = watch.no_revision(old), watch.no_revision(new)
        if category in FAMILIES or name.startswith(("gst-plugins-", "gstreamer")):
            groups.setdefault(("gst" if name.startswith("gst") else category, *versions), []).append((cp, old, new))
        else:
            groups[cp, old] = [(cp, old, new)]
        if cp == watch.KERNEL:
            groups[cp, old].append(("virtual/dist-kernel", old.split("-")[0], new))
    return list(groups.values())


def rebuilds(slots: dict[str, tuple[str, str]], published: dict) -> list[str]:
    """CPVs of the published packages that were built for another subslot of these.

    slots: package -> (slot, subslot) of its new version."""
    out = []
    for entry in published.values():
        for key_ in ("RDEPEND", "PDEPEND", "DEPEND"):
            for atom in re.findall(r"[a-z0-9-]+/[^\s\[]+=(?=[\s\[]|$)", entry.get(key_, "")):
                name, _, slot = atom.rstrip("=").partition(":")
                main, _, sub = slot.partition("/")
                cp = cp_of(name)
                if cp in slots and sub and slots[cp][0] == main and slots[cp][1] != sub:
                    out.append(entry["CPV"])
    return sorted(set(out))


def split(groups: list[dict], count: int) -> list[list[str]]:
    """The atoms of each job.  The packages to build again follow what they are built for."""
    jobs: list[list[str]] = [[] for _ in range(count)]
    for g in sorted(groups, key=lambda g: -len(g["atoms"] + g["again"])):
        if len(g["atoms"] + g["again"]) <= 15:
            min(jobs, key=len).extend(g["atoms"] + g["again"])
        elif g["again"]:
            for n, job in enumerate(jobs):
                job += g["atoms"] + g["again"][n::count]
        else:
            for n, job in enumerate(jobs):
                job += g["atoms"][n::count]
    return [job for job in jobs if job]


# --- the recipes ---

class Recipes:
    """Changes ::yoicore in place.  Each update that worked is added to git's
    index, from which a failed one is undone."""

    def __init__(self, trees: dict[str, Path]):
        self.trees = trees
        self.heads = {k: sh("git", "-C", str(t), "rev-parse", "HEAD").strip() for k, t in trees.items()}

    def keep(self) -> None:
        sh("git", "add", "-A", "repo/yoicore")

    def undo(self) -> None:
        sh("git", "checkout", "-q", "--", "repo/yoicore")
        sh("git", "clean", "-fdq", "repo/yoicore")

    def source(self, cpv: str) -> tuple[str, str]:
        for line in (REPO / "IMPORTS").read_text().splitlines():
            if line.startswith(cpv + "\t"):
                tree, _, commit = line.split("\t")[1].partition("@")
                return tree, commit
        raise Refused("no line in IMPORTS")

    def renamed(self, cpv: str, new: str, line: str | None = None) -> None:
        text = (REPO / "IMPORTS").read_text()
        rest = (line if line is not None else r"\1").replace("\t", r"\t")
        text = re.sub(rf"^{re.escape(cpv)}\t(.*)$", rf"{new}\t{rest}", text, count=1, flags=re.M)
        (REPO / "IMPORTS").write_text(text)

    def update(self, cp: str, old: str, new: str) -> None:
        name = cp.split("/")[1]
        here = REPO / cp
        ours, target = here / f"{name}-{old}.ebuild", here / f"{name}-{new}.ebuild"
        if not ours.exists() or target.exists():
            raise Refused("the report is not of this tree")
        if re.search(rf"[=~]{re.escape(cp)}-\d", "".join(
                f.read_text() for f in (REPO / "profiles/yoicore/amd64").iterdir() if f.is_file())):
            raise Refused("the profile names its version")
        tree, commit = self.source(f"{cp}-{old}")
        theirs = self.trees.get(tree, Path()) / cp
        source = theirs / target.name
        if cp == "virtual/dist-kernel" and not source.exists():  # often there as _p1 only; the kernel takes both
            source = max(theirs.glob(f"{name}-{new}_p*.ebuild"), default=source)
        if cp in watch.AUTHORS and not source.exists():
            return self.same_recipe(cp, old, new)
        if tree not in self.trees or not source.exists():
            raise Refused(f"{new} is not in {tree} yet")

        def before(path: str) -> bytes | None:
            """A file as it was when we took it."""
            return download(f"{MIRROR}/{tree}/{commit}/{cp}/{path}")

        now = ig.rewrite_keywords(source.read_text())
        # Our revision can be one of our own: the recipe it was made from has another.
        revisions = [old, *(f"{watch.no_revision(old)}{r}" for r in ("", *(f"-r{n}" for n in range(1, 10))))]
        base = next((b for v in revisions if (b := before(f"{name}-{v}.ebuild")) is not None), None)
        if base is None:
            raise Refused("the recipe ours was made from is gone")
        with tempfile.TemporaryDirectory() as tmp:
            for f, text in (("ours", ours.read_text()), ("base", ig.rewrite_keywords(base.decode())), ("new", now)):
                (Path(tmp) / f).write_text(text)
            merged = subprocess.run(["git", "merge-file", "-p", "ours", "base", "new"], cwd=tmp,
                                    capture_output=True, text=True)
            lost = [h for h in re.findall(r"^<<<<<<< .*?\n(.*?)^=======$", merged.stdout, flags=re.M | re.S)
                    if not all(re.fullmatch(r'\s*(PATCHES=\(|\)|#.*|"\$\{FILESDIR\}/[^"]+"(\s+#.*)?|)', line)
                               for line in h.splitlines())]
            if lost and not cp.startswith("kde-"):
                raise Refused("our changes of the recipe do not fit the new one")
            text = subprocess.run(["git", "merge-file", "-p", "--theirs", "ours", "base", "new"], cwd=tmp,
                                  capture_output=True, text=True).stdout if merged.returncode else merged.stdout
            # One program of hundreds must not stop a release of KDE: its try on a real system decides.
            text += "".join(f"\n# Left out by tools/auto_update.py, it did not fit {new}:\n"
                            + re.sub(r"^(?=.)", "# ", h, flags=re.M) for h in lost)
            own = [line for line in patches((Path(tmp) / "ours").read_text())
                   if line not in patches(base.decode()) and line not in patches(now)]
        ours.unlink()
        target.write_text(text)
        for f in sorted((theirs / "files").rglob("*")) if (theirs / "files").is_dir() else []:
            mine = here / "files" / f.relative_to(theirs / "files")
            if not f.is_file() or mine.exists() and mine.read_bytes() == f.read_bytes():
                continue
            if mine.exists() and (was := before(f"files/{f.relative_to(theirs / 'files')}")) != mine.read_bytes():
                if was == f.read_bytes():  # only we changed it
                    continue
                raise Refused(f"our files/{mine.name} differs from the new one")
            mine.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(f, mine)
        lines = {line for m in (here / "Manifest", theirs / "Manifest") if m.exists()
                 for line in m.read_text().splitlines() if line}
        if lines:
            (here / "Manifest").write_text("".join(f"{line}\n" for line in sorted(lines)))
        if own:
            text = self.own_patches(cp, old, new, own, text)
            target.write_text(text)
        ig.copy_licenses(ig.license_names(text), self.trees["gentoo"], REPO, list(self.trees.values()))
        dirs = [t / "eclass" for t in self.trees.values()]
        for eclass in ig.eclass_closure(ig.inherited(text), [REPO / "eclass", *dirs]):
            if not (REPO / "eclass" / f"{eclass}.eclass").exists():
                ig.copy_eclass(ig.find_eclass(eclass, dirs), REPO / "eclass" / f"{eclass}.eclass")
        stable = "amd64" in (ig.keywords(source.read_text()) or ["amd64"])
        self.renamed(f"{cp}-{old}", f"{cp}-{new}", "\t".join(
            [f"{tree}@{self.heads[tree]}", datetime.date.today().isoformat()] + ([] if stable else ["testing"])))

    def own_patches(self, cp: str, old: str, new: str, own: list[str], text: str) -> str:
        """The recipe with those of our patches that the new source still needs, at its end."""
        name = cp.split("/")[1]
        files, target = REPO / cp / "files", REPO / cp / f"{name}-{new}.ebuild"
        text = "".join(line for line in text.splitlines(keepends=True) if not any(f"/{x}\"" in line for x in own))
        target.write_text(text)
        keep, left = [], []
        with tempfile.TemporaryDirectory() as tmp:
            dist, source = Path(tmp) / "dist", Path(tmp) / "source"
            source.mkdir()
            if emerge("--fetchonly", "--nodeps", f"={cp}-{new}", DISTDIR=str(dist)).returncode:
                raise Refused("its source cannot be downloaded yet")
            for archive in sorted(dist.iterdir()) if dist.is_dir() else []:
                if archive.is_file() and ".tar" in archive.name or archive.suffix == ".tgz":
                    subprocess.run(["tar", "-xf", archive, "-C", source], capture_output=True)
            trees = [d for d in source.iterdir() if d.is_dir()]
            top = max(trees, key=lambda d: d.name.startswith(name), default=None)

            def fits(patch: Path, *options: str) -> bool:  # as eapply
                return subprocess.run(["patch", "-p1", "-f", "-s", "-g0", "--no-backup-if-mismatch", *options, "-i", patch],
                                      cwd=top, capture_output=True).returncode == 0
            for x in own:
                # With its name written out: ${P} is another version now.
                file = x.replace("${PN}", name).replace("${PV}", watch.no_revision(old)).replace(
                    "${P}", f"{name}-{watch.no_revision(old)}")
                if top is None or not (files / file).is_file():
                    raise Refused(f"our {file} cannot be tried")
                if fits(files / file, "--dry-run"):
                    fits(files / file)
                    keep.append(file)
                elif not fits(files / file, "--dry-run", "-R"):  # else its authors have it now
                    if not cp.startswith("kde-"):
                        raise Refused(f"our {file} does not fit the new one")
                    left.append(file)
        for what, names in (("kept", keep), ("does not fit, left out", left)):
            if names:
                print(f"{cp}-{new}: our patches, {what}:", *names)
        if left:
            text += f"\n# Left out by tools/auto_update.py, they do not fit {new}:\n" + "".join(f"# {x}\n" for x in left)
        if keep:
            text += "\nPATCHES+=(\n" + "".join(f'\t"${{FILESDIR}}/{x}"\n' for x in keep) + ")\n"
        return text

    def same_recipe(self, cp: str, old: str, new: str) -> None:
        """Their authors published it, the trees do not have it: our recipe, another version."""
        name = cp.split("/")[1]
        (REPO / cp / f"{name}-{old}.ebuild").rename(REPO / cp / f"{name}-{new}.ebuild")
        self.renamed(f"{cp}-{old}", f"{cp}-{new}")
        # shortcut: the first download over HTTPS is trusted; a signature check when a recipe has verify-sig.
        if emerge("--fetchonly", "--digest", "--nodeps", f"={cp}-{new}").returncode:
            raise Refused("its source cannot be downloaded")

    def again(self, cpv: str) -> str:
        """The next revision: computers see a package built again only by its number."""
        cp = cp_of(cpv)
        version = cpv.removeprefix(cp + "-")
        revision = re.search(r"-r(\d+)$", version)
        new = f"{watch.no_revision(version)}-r{int(revision[1]) + 1 if revision else 1}"
        ours = REPO / cp / f"{cp.split('/')[1]}-{version}.ebuild"
        if not ours.exists():
            there = [ig.ebuild_version(cp.split("/")[1], f) for f in (REPO / cp).glob("*.ebuild")]
            if len(there) == 1:  # newer than the published one already: that one
                return f"{cp}-{there[0]}"
            raise Refused(f"{cpv} must be built again, but its newer recipe is not published yet")
        ours.rename(ours.with_name(f"{cp.split('/')[1]}-{new}.ebuild"))
        self.renamed(cpv, f"{cp}-{new}")
        return f"{cp}-{new}"

    def resolve(self, cpvs: list[str]) -> tuple[dict[str, tuple[str, str]], list[str]]:
        """({package: (slot, subslot)} as far as emerge says, packages imported because these need them)."""
        imported: list[str] = []
        while True:
            run = emerge("--pretend", "--oneshot", "--verbose", *(f"={c}" for c in cpvs))
            text = re.sub(r"\x1b\[[0-9;]*m", "", run.stdout + run.stderr)
            # The cycles of the base system (attr, gettext) are there with every package.
            if run.returncode == 0 or "circular dependencies" in text:
                found = re.findall(r"^\[ebuild[^\]]*\] ([^\s:]+)(?::([^\s/:]+)(?:/([^\s:]+))?)?::yoicore", text, flags=re.M)
                return {cp_of(cpv): (slot or "0", sub or slot or "0")
                        for cpv, slot, sub in found if cpv in cpvs}, imported
            missing = re.search(r'there are no ebuilds (?:built with USE flags )?to satisfy "([^"]+)"', text)
            cp = package_of(missing[1]) if missing else ""
            tree = next((t for t in self.trees.values() if (t / cp).is_dir()), None) if cp else None
            if not tree or (REPO / cp).exists() or len(imported) == IMPORTED:
                why = next((line for line in text.splitlines() if re.match(r"(!!!|emerge:|\[blocks B)", line)), "emerge fails")
                raise Needs(cp, re.sub(r"\s+", " ", missing[0] if missing else why)[:200])
            try:
                ig.import_package(cp, tree, REPO, allow_testing=True, masters=[t for t in self.trees.values() if t != tree])
            except SystemExit as e:
                raise Refused(f"needs {cp}: {e}") from None
            sh("git", "checkout", "-q", "--", "repo/yoicore/eclass")  # ours stay as they are; new ones are added
            imported.append(cp)


def patches(text: str) -> list[str]:
    """Those of its PATCHES=( ... ), each on a line of its own."""
    return re.findall(r'^\s*"\$\{FILESDIR\}/([^"]+\.(?:patch|diff))"', text, flags=re.M)


def emerge(*arguments: str, **more: str) -> subprocess.CompletedProcess:
    env = {**os.environ, "WORKDIR": os.environ.get("WORKDIR", "/tmp/auto-update"), **more}
    Path(env["WORKDIR"]).mkdir(parents=True, exist_ok=True)
    return subprocess.run([TOP / "tests/portage/emerge.sh", *arguments], capture_output=True, text=True, env=env)


def unpublished(published: dict) -> list[str]:
    """Recipes whose package is published in an older version only: a build or a publication that was lost."""
    have = {entry["CPV"] for entry in published.values()}
    slots = collections.defaultdict(set)
    for cp, slot in published:
        slots[cp].add(slot)
    out = []
    for cp, known in slots.items():
        name = cp.split("/")[1]
        for f in (REPO / cp).glob("*.ebuild"):
            version = ig.ebuild_version(name, f)
            if f"{cp}-{version}" not in have and ig.ebuild_slot(f.read_text(), version, name) in known:
                out.append(f"{cp}-{version}")
    return sorted(out)


def taken(groups: list[dict]) -> set[str]:
    return {cp_of(atom[1:]) for g in groups for atom in g["atoms"] + g["again"]}


def prepare(recipes: Recipes, members: list, others: dict, held: dict, published: dict) -> dict:
    """The group of these updates, with those they need and what must be built again."""
    first, members, stay = len(members), list(members), set()
    while True:
        cpvs = [f"{cp}-{new}" for cp, _, new in members]
        names = {cp for cp, _, _ in members}
        users = {u for cp, _, new in members for u in held.get((cp, new), ("", ""))[1].split()[1:]
                 if held[cp, new][1].startswith("rebuild ")}
        more = None
        for n, member in enumerate(members):
            try:
                recipes.update(*member)
            except Refused:
                if n < first:
                    raise
                more = member  # only asked for by others: without its new version
        if more:
            members.remove(more)
            stay.add(more[0])
            recipes.undo()
            continue
        try:
            slots, imported = recipes.resolve(cpvs)
        except Needs as e:
            if e.package not in others or e.package in names | stay:
                raise
            members.append(others[e.package])
            recipes.undo()
            continue
        users = sorted(u for u in users | set(rebuilds(slots, published)) if cp_of(u) not in names)
        if len(users) > REBUILDS:
            raise Refused(f"{len(users)} packages would have to be built again")
        # Those that have a newer version too get it now.
        if newer := [others[cp] for cp in map(cp_of, users) if cp in others and cp not in stay]:
            members += dict.fromkeys(newer)
            recipes.undo()
            continue
        return {"atoms": [f"={c}" for c in cpvs], "again": [f"={recipes.again(u)}" for u in users],
                "members": [list(m) for m in members], "imported": imported}


def plan(a: argparse.Namespace) -> int:
    today = datetime.date.today()
    published = binhost_links.parse(a.published.read_text(errors="replace"))
    held = read_held(HELD.read_text()) if HELD.exists() else {}
    rules = BY_HAND.read_text()
    recipes = Recipes({"gentoo": a.gentoo, "guru": a.guru})
    base = sh("git", "rev-parse", "HEAD").strip()
    todo = [u for u in wanted(a.watch.read_text()) if not by_hand(u[0], u[2], rules)]
    groups, refused, room = [], [], a.max

    def waits(member: tuple[str, str, str]) -> bool:
        return held.get((member[0], member[2]), ("",))[0] > today.isoformat()

    others = {cp: (cp, old, new) for cp, old, new in todo if not waits((cp, old, new))}
    for members in sorted(grouped(todo), key=len, reverse=True):  # a big one needs the night for itself
        members = [m for m in members if m[0] not in taken(groups)]
        if not members or any(map(waits, members)) or len(members) > room and groups:
            continue
        try:
            group = prepare(recipes, members, others, held, published)
        except (Refused, OSError, SystemExit) as e:
            recipes.undo()
            if isinstance(e, OSError):
                e = f"{e}: no answer yet"
            print(f"refused: {' '.join(cp for cp, _, _ in members)}: {e}")
            refused += [[cp, new, str(e)] for cp, _, new in members]
            continue
        recipes.keep()
        groups.append(group)
        print("taken:", *group["atoms"], f"(+{len(group['again'])} to build again)" if group["again"] else "")
        room -= len(group["atoms"] + group["again"])
        if room <= 0:
            break
    planned = {atom[1:] for g in groups for atom in g["atoms"] + g["again"]}
    for cpv in unpublished(published):
        cp = cp_of(cpv)
        version = cpv.removeprefix(cp + "-")
        if room > 0 and cpv not in planned and held.get((cp, version), ("",))[0] <= today.isoformat():
            groups.append({"atoms": [f"={cpv}"], "again": [], "members": [[cp, version, version]], "imported": []})
            room -= 1
    a.out.mkdir(parents=True, exist_ok=True)
    (a.out / "changes.patch").write_bytes(subprocess.run(
        ["git", "diff", "--cached", "--binary", base, "--", "repo/yoicore"], cwd=TOP, check=True, capture_output=True).stdout)
    (a.out / "plan.json").write_text(json.dumps(
        {"base": base, "groups": groups, "refused": refused, "jobs": split(groups, a.jobs)}, indent=1))
    return 0


# --- the packages ---

def harvest(a: argparse.Namespace) -> int:
    """Only what this job built: the others came from the binhost."""
    def made(block: str) -> tuple[str, str]:
        return field(block, "CPV"), field(block, "SHA1")
    header, built = blocks((a.pkgdir / "Packages").read_text()) if (a.pkgdir / "Packages").exists() else ("", [])
    old = {made(b) for b in blocks(a.published.read_text(errors="replace"))[1]}
    new = {}
    for b in built:  # of two builds of one version, the last one
        if made(b) not in old and int(field(b, "BUILD_TIME") or 0) >= int(field(new.get(field(b, "CPV"), ""), "BUILD_TIME") or 0):
            new[field(b, "CPV")] = b
    write(a.out, header, {b: a.pkgdir for b in new.values()})
    return 0


def write(out: Path, header: str, entries: dict[str, Path]) -> None:
    out.mkdir(parents=True, exist_ok=True)
    for b, source in entries.items():
        target = out / field(b, "PATH")
        target.parent.mkdir(parents=True, exist_ok=True)
        if not target.exists():
            os.link(source / field(b, "PATH"), target)
    header = re.sub(r"^PACKAGES: .*", f"PACKAGES: {len(entries)}", header, flags=re.M)
    (out / "Packages").write_text("\n\n".join([header, *entries]) + "\n\n")


def findings(text: str, system: set[str]) -> set[tuple[str, str, str]]:
    """(package, what it lacks, package that has or had it) in a list of packages."""
    from binhost_deps import unsatisfied  # needs the engine's Python modules
    out = {(user, atom, package_of(atom))
           for atom, users in unsatisfied(text).items() for user in users}
    return out | set(binhost_links.undeclared(text, system))


def check(groups: list[dict], built: dict[str, str], published: str, problems) -> tuple[list[dict], dict[int, str]]:
    """(groups that can be published, {index of the others: why}).

    built: {CPV: block}; problems(text) -> findings of a list of packages."""
    why: dict[int, str] = {}
    owners = collections.defaultdict(list)  # package -> groups that bring it
    for n, g in enumerate(groups):
        cpvs = [atom[1:] for atom in g["atoms"] + g["again"]]
        for cp in [*map(cp_of, cpvs), *g["imported"]]:
            owners[cp].append(n)
        if lost := [c for c in cpvs if c not in built]:
            why[n] = "not built: " + " ".join(lost[:5])
    had = problems(published)
    provided = collections.defaultdict(set)
    for entry in binhost_links.parse(published).values():
        for soname in binhost_links.sonames(entry.get("PROVIDES", "")):
            provided[soname].add(entry["CP"])
    @functools.lru_cache(maxsize=None)
    def alone(n: int) -> set:
        """What this update does without the others."""
        return problems(published + "\n\n" + "\n\n".join(b for cpv, b in built.items() if n in owners.get(cp_of(cpv), [])))

    while True:
        good = [n for n in range(len(groups)) if n not in why]
        chosen = {cp for cp, ns in owners.items() if set(ns) & set(good)}
        text = published + "\n\n" + "\n\n".join(b for cpv, b in built.items() if cp_of(cpv) in chosen)
        bad: dict[int, set[str]] = collections.defaultdict(set)
        external: dict[int, set[str]] = collections.defaultdict(set)
        for user, lack, provider in problems(text) - had:
            own = [n for n in owners.get(user, []) if n in good]
            cause = [n for cp in ({provider} if provider != "-" else provided.get(lack, set()))
                     for n in owners.get(cp, []) if n in good]
            if not own and not cause:  # it no longer brings something that others got from it
                cause = [n for n in good if (user, lack, provider) in alone(n)] or good
            for n in cause if not own else own:
                bad[n].add(f"{user} lacks {lack}")
                if not own:
                    external[n].add(user)
        if not bad:
            return [groups[n] for n in good], why
        entries = binhost_links.parse(published).values()
        for n, texts in bad.items():
            # Packages outside the update: the next attempt builds them again too.
            why[n] = "rebuild " + " ".join(
                sorted(e["CPV"] for e in entries if e["CP"] in external[n])) if external[n] else "; ".join(sorted(texts)[:3])


def gate(a: argparse.Namespace) -> int:
    the_plan = json.loads((a.plan / "plan.json").read_text())
    published = a.published.read_text(errors="replace")
    header, built, source = "", {}, {}
    for d in sorted(a.built):
        head, entries = blocks((d / "Packages").read_text())
        header = header or head
        for b in entries:
            if field(b, "CPV") not in built:
                built[field(b, "CPV")], source[field(b, "CPV")] = b, d
    system = set(binhost_links.ATOM.findall(re.sub(
        r"(?m)#.*|^\*", "", (REPO / "profiles/yoicore/amd64/packages").read_text())))
    good, why = check(the_plan["groups"], built, published, functools.partial(findings, system=system))
    known = {cp for cp, _ in binhost_links.parse(published)}
    chosen = {atom[1:] for g in good for atom in g["atoms"] + g["again"]}
    needed = {cp for g in good for cp in g["imported"]}
    chosen |= {cpv for cpv in built if key(built[cpv])[0] not in known and key(built[cpv])[0] in needed}
    write(a.out, header, {built[cpv]: source[cpv] for cpv in sorted(chosen)})
    # A first round that ran out of time, without the second one, is no verdict.
    ran = {d.name.rsplit("-", 1)[1] for d in a.built
           if d.name.startswith("built-2-") or (d / "state").read_text().strip() != "continue"}
    lost = {atom for n, job in enumerate(the_plan["jobs"]) if str(n) not in ran for atom in job}
    for n in why:
        if lost & {*the_plan["groups"][n]["atoms"], *the_plan["groups"][n]["again"]}:
            why[n] = NO_FAULT
    failed = [[cp, new, why[n]] for n in why for cp, _, new in the_plan["groups"][n]["members"]]
    (a.out / "gate.json").write_text(json.dumps({"good": good, "failed": failed}, indent=1))
    for cp, new, reason in failed:
        print(f"refused: {cp}-{new}: {reason}")
    print(f"{len(good)} updates passed, {len(chosen)} packages")
    return 0


# --- the end ---

def finish(a: argparse.Namespace) -> int:
    """In a clean checkout of main."""
    today = datetime.date.today()
    the_plan = json.loads((a.plan / "plan.json").read_text())
    gated = json.loads((a.candidate / "gate.json").read_text())
    broken = dict(line.split("\t", 1) for line in a.broken.read_text().split("\n") if line) if a.broken.exists() else {}
    failed = the_plan["refused"] + gated["failed"]
    header, entries = blocks((a.candidate / "Packages").read_text())
    with tempfile.TemporaryDirectory() as tmp:
        tree = Path(tmp) / "tree"
        sh("git", "worktree", "add", "-q", "--detach", str(tree), the_plan["base"])
        try:
            if (a.plan / "changes.patch").stat().st_size:
                sh("git", "-C", str(tree), "apply", str((a.plan / "changes.patch").resolve()))
            theirs = tree / "repo/yoicore"
            imports = {line.split("\t")[0]: line for line in (theirs / "IMPORTS").read_text().splitlines()}
            kept: set[str] = set()

            def packages_of(g: dict) -> list[str]:
                return [*(cp_of(atom[1:]) for atom in g["atoms"] + g["again"]), *g["imported"]]
            dropped: set[str] = set()
            while True:  # nor what was built against an update that stays out
                before = len(dropped)
                for g in gated["good"]:
                    packages = packages_of(g)
                    if ("*" in broken or broken.keys() & {*packages} or changed(the_plan["base"], packages)
                            or any(key(b)[0] in packages and needs(b) & dropped for b in entries)):
                        dropped.update(packages)
                if len(dropped) == before:
                    break
            for g in gated["good"]:
                cpvs = [atom[1:] for atom in g["atoms"] + g["again"]]
                packages = packages_of(g)
                if bad := [f"{p}: {broken[p]}" for p in packages if p in broken] or ([broken["*"]] if "*" in broken else []):
                    failed += [[cp, new, bad[0]] for cp, _, new in g["members"]]
                    continue
                if dropped & {*packages}:
                    print("left for tomorrow, changed on main meanwhile or needs one that stays out:", *cpvs)
                    continue
                kept.update(packages)
                apply(theirs, packages, imports)
                print("updated:", *cpvs)
        finally:
            sh("git", "worktree", "remove", "--force", str(tree))
    write(a.out, header, {b: a.candidate for b in entries if key(b)[0] in kept})
    rows = read_held(HELD.read_text()) if HELD.exists() else {}
    rows = {k: v for k, v in rows.items() if v[0] >= (today - datetime.timedelta(60)).isoformat() and k[0] not in kept}
    for n, (cp, new, why) in enumerate(failed):
        rebuild = why.startswith("rebuild ") and not rows.get((cp, new), ("", ""))[1].startswith("rebuild ")
        # One bad update spoils the whole batch: spread over the next days, the good ones get through.
        # A package that stops its machine each time costs the others of its job their night.
        days = 1 + n % 7 if why == broken.get("*") else 7 + n % 7 if why == NO_FAULT == rows.get((cp, new), ("", ""))[1] else 0 if rebuild or why.endswith("yet") else WAIT
        later = today + datetime.timedelta(days)
        rows[cp, new] = later.isoformat(), re.sub(r"\s+", " ", why)
    HELD.write_text("# Updates that the robot could not make: package, version, tried again from, why (tools/auto_update.py).\n"
                    + "".join("\t".join([*k, *v]) + "\n" for k, v in sorted(rows.items())))
    return 0


def changed(base: str, packages: list[str]) -> bool:
    """On main, since the plan."""
    return subprocess.run(["git", "diff", "--quiet", base, "HEAD", "--", *(f"repo/yoicore/{p}" for p in packages)],
                          cwd=TOP).returncode != 0


def apply(theirs: Path, packages: list[str], imports: dict[str, str]) -> None:
    text = (REPO / "IMPORTS").read_text().splitlines()
    for p in packages:
        shutil.rmtree(REPO / p, ignore_errors=True)
        shutil.copytree(theirs / p, REPO / p, symlinks=True)
        places = [n for n, line in enumerate(text) if ig.is_version_of(line.split("\t")[0], p)]
        at = places[0] if places else len(text)
        text = [line for n, line in enumerate(text) if n not in places]
        text[at:at] = [line for cpv, line in imports.items() if ig.is_version_of(cpv, p)]
    (REPO / "IMPORTS").write_text("\n".join(text) + "\n")
    # New eclasses and licences harm nobody.
    for d in ("eclass", "licenses"):
        for f in (theirs / d).iterdir():
            if f.is_file() and not (REPO / d / f.name).exists():
                shutil.copy2(f, REPO / d / f.name)
    categories = REPO / "profiles/categories"
    categories.write_text("".join(f"{c}\n" for c in sorted(
        {*categories.read_text().split(), *(p.split("/")[0] for p in packages)})))


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    commands = parser.add_subparsers(dest="command", required=True)
    for function, paths in ((plan, "gentoo guru watch published out"), (harvest, "pkgdir published out"),
                            (gate, "plan published out"), (finish, "plan candidate broken out")):
        p = commands.add_parser(function.__name__)
        for name in paths.split():
            p.add_argument(name, type=Path)
        p.set_defaults(function=function)
        if function is plan:
            p.add_argument("--max", type=int, default=48, help="packages to build")
            p.add_argument("--jobs", type=int, default=4)
        if function is gate:
            p.add_argument("built", type=Path, nargs="*")
    a = parser.parse_args()
    return a.function(a)


if __name__ == "__main__":
    sys.exit(main())
