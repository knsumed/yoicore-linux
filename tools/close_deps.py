#!/usr/bin/env python3
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Import missing dependencies until a set of targets resolves in ::yoicore.

Loop:
  1. run `emerge --pretend --emptytree TARGETS` with the real Portage
     (tests/portage/emerge.sh),
  2. if Portage reports `there are no ebuilds to satisfy "ATOM"`, import that
     package from Gentoo with tools/import_gentoo.py,
  3. repeat until the targets resolve, or stop on any other error.

At the end, the resolved merge list is written to --list (one cpv per line)
so that the package count can be checked against the MVP scope (roadmap J2.2).

Environment: PORTAGE_SRC and YOI_BASH, as for tests/portage/emerge.sh.
"""

from __future__ import annotations

import argparse
import re
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

TOP = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(TOP / "tools"))
import import_gentoo  # noqa: E402

_MISSING_RE = re.compile(r'there are no ebuilds to satisfy "([^"]+)"')
_ECLASS_RE = re.compile(r"([\w+.-]+)\.eclass could not be found by inherit\(\)")
_CIRCULAR_RE = re.compile(r"Error: circular dependencies")
_MERGE_RE = re.compile(r"^\[(?:ebuild|binary)\s+[^\]]*\]\s+(\S+)", re.MULTILINE)
_CYCLE_MEMBER_RE = re.compile(r"\(([\w+.-]+/[\w+.-]+)-\d[^\s:,]*(?::[^\s,]*)?::\S+, ebuild scheduled")
_USE_CHANGES_RE = re.compile(r"The following USE changes are necessary|has unmet requirements"
                             r"|resulting in a slot conflict")
_REQUIRER_RE = re.compile(r'\(dependency required by "([^"\s]+?)(?:::\S+)?" \[ebuild\]\)')
_UNMET_RE = re.compile(r"has unmet requirements\.\n- (\S+?)::")
_BUILT_WITH_RE = re.compile(r'no ebuilds built with USE flags to satisfy "([^"]+)"')
_KEYWORD_RE = re.compile(r"^- (\S+?)::\S+ \(masked by: missing keyword\)", re.M)
MAX_OTHER_VERSIONS = 8
PROVIDED_TSV = TOP / "bootstrap" / "portage" / "stage0-provided.tsv"
BOOTSTRAP_USE = TOP / "bootstrap" / "portage" / "package.use.bootstrap"
STAGE0_USE = TOP / "bootstrap" / "portage" / "package.use.stage0"
# PMS version: letters only as one trailing letter or a suffix, so a name part
# like "-75dpi" (media-fonts/font-adobe-75dpi) is not read as a version.
_VER = r"\d+(?:\.\d+)*[a-z]?(?:_(?:alpha|beta|pre|rc|p)\d*)*(?:-r\d+)?"
_CPV_RE = re.compile(rf"^([\w+.-]+/[\w+-]+?)-({_VER})(?:::\S+)?$")


def atom_to_cp(atom: str) -> str:
    """Strip operators, version, slot and USE deps from a dependency atom."""
    a = re.sub(r"^[<>=~!]+", "", atom)
    a = re.split(r"[:\[]", a, maxsplit=1)[0]
    a = a.rstrip("*")
    m = re.match(rf"^([\w+.-]+/[\w+-]+?)(?:-{_VER})?$", a)
    if not m:
        raise ValueError(f"cannot parse atom {atom!r}")
    return m.group(1)


def atom_slot(atom: str) -> str | None:
    """`cat/pkg:4.1.2[foo]` -> '4.1.2'; None without a fixed slot (`:=`, `:*`)."""
    m = re.search(r":([\w.+-]+)(?:/[\w.+-]*)?=?(?:\[|$)", atom)
    return m.group(1) if m else None


def resolve(targets: list[str]) -> subprocess.CompletedProcess:
    """emerge --pretend --emptytree; the whole resolved graph is also written
    to depgraph_path() (pipeline/portage-tool.sh, YOI_DEPGRAPH_LIST)."""
    cmd = [str(TOP / "tests/portage/emerge.sh"), "--pretend", "--emptytree",
           "--color=n", "--nospinner", *targets]
    path = depgraph_path()
    path.unlink(missing_ok=True)
    env = dict(os.environ, YOI_DEPGRAPH_LIST=str(path))
    return subprocess.run(cmd, capture_output=True, text=True, env=env)


def depgraph_path() -> Path:
    return Path(os.environ.get("WORKDIR", tempfile.gettempdir())) / "depgraph.list"


def resolved_packages(output: str, graph: Path) -> list[str]:
    """Every package to merge.  Portage prints its merge list only up to a
    dependency cycle; the graph file has them all, when it was written."""
    if graph.is_file():
        return [l for l in graph.read_text().splitlines() if l]
    return merge_list(output)


def cycle_members(output: str) -> set[str]:
    """Package names (cat/pkg) in the circular-dependency report of Portage."""
    block = output.split("circular dependencies:", 1)[-1].split(" * Note", 1)[0]
    return set(_CYCLE_MEMBER_RE.findall(block))


def stage0_provided(path: Path = PROVIDED_TSV) -> set[str]:
    """cat/pkg of the LFS tools that stage0 lists in package.provided."""
    cps = set()
    for line in path.read_text().splitlines():
        if line.strip() and not line.startswith("#"):
            cps.add(atom_to_cp("=" + line.split("\t")[1]))
    return cps


_SUGGESTION_RE = re.compile(r"^- ([\w+.-]+/[\w+.-]+?)-\d\S* \(Change USE: ([^)]+)\)", re.M)


def cycle_suggestions(output: str) -> set[tuple[str, str]]:
    """(cat/pkg, flag) pairs Portage suggests to break the reported cycle."""
    return {(cp, flag) for cp, flags in _SUGGESTION_RE.findall(output) for flag in flags.split()}


def bootstrap_use(*paths: Path) -> set[tuple[str, str]]:
    """(cat/pkg, flag) pairs of the USE changes stage0 builds with (C44):
    package.use.bootstrap ("/" and ROOT) and package.use.stage0 ("/" only)."""
    pairs = set()
    for path in paths or (BOOTSTRAP_USE, STAGE0_USE):
        for line in path.read_text().splitlines():
            fields = line.split("#", 1)[0].split()
            if fields:
                pairs |= {(atom_to_cp(fields[0]), flag) for flag in fields[1:]}
    return pairs


def cycle_breakable(output: str, provided: set[str],
                    use: set[tuple[str, str]] | None = None) -> bool:
    """A cycle is broken during the real bootstrap only if stage0 provides one
    of its members (e.g. xz-utils <-> elt-patches) or builds with the USE change
    that breaks it (pam -elogind, C44); `go` needing `go` is not."""
    return bool(cycle_members(output) & provided) or bool(cycle_suggestions(output) & (use or set()))


def needs_use_changes(output: str) -> bool:
    """Portage asks for a USE change, or two versions of one slot are needed."""
    return bool(_USE_CHANGES_RE.search(output))


def merge_list(output: str) -> list[str]:
    return _MERGE_RE.findall(output)


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("targets", nargs="+", help="atoms or sets, e.g. @system")
    ap.add_argument("--gentoo", required=True, type=Path)
    ap.add_argument("--repo", type=Path, default=TOP / "repo" / "yoicore")
    ap.add_argument("--max-iterations", type=int, default=500)
    ap.add_argument("--allow-testing", action="store_true")
    ap.add_argument("--other-versions", action="store_true",
                    help="when a package imported in this run does not resolve, try its other versions")
    ap.add_argument("--overlay", action="append", default=[], type=Path, metavar="DIR",
                    help="third-party repository (master: --gentoo) used for packages "
                         "Gentoo does not have; its ~amd64 versions are accepted")
    ap.add_argument("--list", type=Path, help="write the resolved merge list here")
    args = ap.parse_args(argv)

    imported: list[str] = []
    os.environ["WORKDIR"] = tempfile.mkdtemp(prefix="yoi-close-")
    try:
        return _loop(args, imported)
    finally:
        shutil.rmtree(os.environ["WORKDIR"], ignore_errors=True)


def import_from_sources(cp: str, args, slot: str | None, version: str | None = None) -> dict:
    """Import from Gentoo; when Gentoo has no such package, from the overlays."""
    try:
        return import_gentoo.import_package(cp, args.gentoo, args.repo, version=version,
                                            allow_testing=args.allow_testing, slot=slot)
    except SystemExit as exc:
        if f"{cp} not found in" not in str(exc):
            raise
        for overlay in args.overlay:
            if (overlay / cp).is_dir():
                return import_gentoo.import_package(cp, overlay, args.repo, version=version,
                                                    allow_testing=True, slot=slot, masters=[args.gentoo])
        raise


def culprits(output: str) -> list[str]:
    """cat/pkg of the packages whose version may be the cause of a failure:
    the one with unmet requirements or without the wanted USE flag or version,
    then the one that asked for it."""
    cps = []
    if m := _UNMET_RE.search(output):
        cps.append(atom_to_cp("=" + m.group(1)))
    for atom in _BUILT_WITH_RE.findall(output) + _MISSING_RE.findall(output):
        cps.append(atom_to_cp(atom))
    if m := _KEYWORD_RE.search(output):
        cps.insert(0, atom_to_cp("=" + m.group(1)))
    if m := _REQUIRER_RE.search(output):
        cps.append(atom_to_cp("=" + m.group(1)))
    return list(dict.fromkeys(cps))


def repo_slots(pkgdir: Path) -> set[str | None]:
    return {import_gentoo.ebuild_slot(eb.read_text(), import_gentoo.ebuild_version(pkgdir.name, eb), pkgdir.name)
            for eb in pkgdir.glob("*.ebuild")}


def matches(atom: str, version: str) -> bool:
    """Whether a version fits the operator and version of an atom (slot and USE not looked at)."""
    m = re.match(rf"^([<>=~]=?|)[\w+.-]+/[\w+-]+?-({_VER})(\*?)(?=[:\[]|$)", atom)
    if not m or not m.group(1):
        return True
    op, want, glob = m.groups()
    if op == "~":
        version, op = re.sub(r"-r\d+$", "", version), "="
    if glob:
        return re.match(re.escape(want) + r"(?![0-9])", version) is not None
    c = import_gentoo.vercmp(version, want)
    return {"<": c < 0, "<=": c <= 0, "=": c == 0, ">=": c >= 0, ">": c > 0}[op]


def other_slot(atom: str, cp: str, args) -> tuple[str, str] | None:
    """(version, slot) that fits an atom without a slot and can stand next to
    the slots of the package that ::yoicore has."""
    src = next((r / cp for r in [args.gentoo, *args.overlay] if (r / cp).is_dir()), None)
    have = repo_slots(args.repo / cp)
    for ver in other_versions(cp, "", args, limit=None) if None not in have else []:
        slot = import_gentoo.ebuild_slot((src / f"{src.name}-{ver}.ebuild").read_text(), ver, src.name)
        if slot and slot not in have and matches(atom, ver):
            return ver, slot
    return None


def other_versions(cp: str, current: str, args, limit: int | None = MAX_OTHER_VERSIONS) -> list[str]:
    """The other amd64 and ~amd64 versions of a package at its source, newest first."""
    src = next((r / cp for r in [args.gentoo, *args.overlay] if (r / cp).is_dir()), None)
    if src is None:
        return []
    found = []
    for eb in src.glob("*.ebuild"):
        ver = import_gentoo.ebuild_version(src.name, eb)
        text = eb.read_text()
        if import_gentoo.unkeyworded_prerelease(text, ver):
            continue
        kw = import_gentoo.keywords(text) or import_gentoo.eclass_keywords(
            import_gentoo.inherited(text), [args.gentoo / "eclass"])
        if ver != current and not import_gentoo.is_live(ver) and {"amd64", "~amd64"} & set(kw):
            found.append(ver)
    found.sort(key=lambda v: import_gentoo._cmp_key(v), reverse=True)
    return found[:limit]


_PYTHON_COMPAT_RE = re.compile(r"^\s*PYTHON_COMPAT=\([^)]*\)", re.M)
PYTHON_NOTE = "# yoiCore: our only Python is 3.14\n"


def allow_python314(ebuild: Path, newest: int = 13) -> bool:
    """Add 3.14, our only Python, to an ebuild whose newest is 3.13 (or `newest`)."""
    text = ebuild.read_text()
    m = _PYTHON_COMPAT_RE.search(text)
    if not m or "14" in m.group(0):
        return False
    new = re.sub(rf"\.\.{newest}\}}", "..14}", m.group(0))
    if new == m.group(0):
        new = re.sub(rf"\b{newest}\}}", f"{newest},14}}", new)
    if new == m.group(0):
        new = re.sub(rf"python3_{newest}(?!t)", f"python3_{{{newest}..14}}", new)
    if new == m.group(0):
        return False
    ebuild.write_text(text[:m.start()] + PYTHON_NOTE + new + text[m.end():])
    return True


def _loop(args, imported: list[str]) -> int:
    python314: set[str] = set()
    done: set[tuple[str, str | None]] = set()
    versions: dict[str, list[str]] = {}  # packages new in this run: versions not tried yet

    def try_other_version(out: str) -> bool:
        """Import another version of the package that fails, when it is new in this run."""
        if not args.other_versions or "license(s)" in out:
            return False
        for cp in culprits(out):
            while versions.get(cp):
                ver = versions[cp].pop(0)
                try:
                    import_from_sources(cp, args, None, ver)
                except SystemExit:
                    continue
                print(f"other version: {cp}-{ver}", flush=True)
                return True
            # 3.12 only when Python is a build tool: the build itself is then the test.
            build_tool = re.search(r'dev-lang/python:3\.1[23]', out)
            if cp in versions and ("python3_13" in out or build_tool) and cp not in python314:
                python314.add(cp)
                versions[cp] = other_versions(cp, "", args)
                if not versions[cp]:
                    continue
                import_from_sources(cp, args, None, versions[cp].pop(0))
                if any([allow_python314(eb) or (build_tool and allow_python314(eb, 12))
                        for eb in (args.repo / cp).glob("*.ebuild")]):
                    print(f"python3_14 added: {cp}", flush=True)
                    versions[cp] = []
                    return True
        return False

    for _ in range(args.max_iterations):
        proc = resolve(args.targets)
        out = proc.stdout + proc.stderr
        missing = _MISSING_RE.findall(out)
        # With --emptytree and no stage0, a few build-time cycles remain
        # (e.g. xz-utils <-> elt-patches).  They are broken during the real
        # bootstrap by the LFS tools in package.provided (architecture §4),
        # so a cycle with every atom present counts as resolved.
        circular = (bool(_CIRCULAR_RE.search(out)) and not missing
                    and not needs_use_changes(out)
                    and cycle_breakable(out, stage0_provided(), bootstrap_use()))
        if proc.returncode == 0 or circular:
            cpvs = resolved_packages(out, depgraph_path())
            note = " (build-time cycle broken by stage0)" if circular else ""
            print(f"resolved: {len(cpvs)} packages{note}; imported this run: {len(imported)}")
            if args.list:
                args.list.write_text("".join(c + "\n" for c in cpvs))
            return 0
        eclasses = sorted(set(_ECLASS_RE.findall(out)))
        if eclasses and not missing:
            copied = import_gentoo.import_eclasses(eclasses, args.gentoo, args.repo)
            if not copied:
                sys.stderr.write(out[-4000:])
                print(f"\nstopped: eclass(es) {eclasses} not importable", file=sys.stderr)
                return 1
            print(f"imported eclasses {' '.join(copied)}", flush=True)
            continue
        if not missing:
            if try_other_version(out):
                continue
            sys.stderr.write(out[-4000:])
            print(f"\nstopped: unresolved for another reason; imported this run: {len(imported)}",
                  file=sys.stderr)
            return 1
        cp = atom_to_cp(missing[0])
        slot = atom_slot(missing[0])
        # An import that has already been made did not satisfy the atom either.
        if (args.repo / cp).is_dir() and (slot is None or (cp, slot) in done
                                          or slot in repo_slots(args.repo / cp)):
            if args.other_versions and slot is None and (found := other_slot(missing[0], cp, args)):
                import_from_sources(cp, args, found[1], found[0])
                imported.append(f"{cp}-{found[0]}")
                print(f"imported {cp}-{found[0]} (additional SLOT {found[1]})  (needed by {missing[0]})",
                      flush=True)
                continue
            if try_other_version(out):
                continue
            sys.stderr.write(out[-4000:])
            print(f"\nstopped: {cp} exists in ::yoicore but does not satisfy {missing[0]!r}",
                  file=sys.stderr)
            return 1
        done.add((cp, slot))
        new = not (args.repo / cp).is_dir()
        if new:
            slot = None  # first version of a package: plain import
        try:
            r = import_from_sources(cp, args, slot)
        except SystemExit as exc:
            if try_other_version(out):
                continue
            print(f"stopped: cannot import {cp}: {exc}", file=sys.stderr)
            return 1
        if new:
            versions[cp] = other_versions(cp, r["version"], args)
        imported.append(f"{cp}-{r['version']}")
        extra = f" (additional SLOT {slot})" if slot else ""
        print(f"imported {cp}-{r['version']}{extra}  (needed by {missing[0]})", flush=True)
    print("stopped: too many iterations", file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main())
