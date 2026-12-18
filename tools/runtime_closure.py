#!/usr/bin/env python3
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Count what a set really installs: runtime closure versus full build list.

`emerge --pretend --emptytree @system` lists everything that must be *built*,
build-time dependencies included.  The stage3 and the installed system only
keep the *runtime* closure (RDEPEND + PDEPEND, with the profile's USE).  This
tool takes the merge list from an emerge log and walks the runtime
dependencies from the set's atoms, so roadmap §4 can report both numbers.

Usage:
  WORKDIR=$(mktemp -d) tests/portage/emerge.sh --pretend --emptytree \\
      --color=n --nospinner @system > pretend.log
  tools/runtime_closure.py --config-root "$WORKDIR/cfg" --log pretend.log \\
      --set repo/yoicore/profiles/yoicore/amd64/packages --out runtime.txt
  (or --set repo/yoicore/sets/yoicore-reference)
  With a dependency cycle the log's merge list is cut short: pass instead
  --graph LIST, written by tools/close_deps.py --list.

Environment: PORTAGE_SRC (Portage checkout).  PORTAGE_REPOSITORIES is set to
::yoicore only, as tests/portage/emerge.sh does.
"""

from __future__ import annotations

import argparse
import os
import re
import sys
from pathlib import Path

TOP = Path(__file__).resolve().parent.parent
DEFAULT_PACKAGES = TOP / "repo/yoicore/profiles/yoicore/amd64/packages"
# Not compiled, or no code of their own: excluded from the §4 count.
NOT_COUNTED = re.compile(r"^(virtual|acct-group|acct-user|perl-core|app-alternatives|sec-keys)/")
_ENTRY_RE = re.compile(r"^\[(?:ebuild|binary|nomerge)[^\]]*\]\s+(\S+?)(?:::\S+)?\s", re.M)


def merge_list(log: str) -> list[str]:
    return sorted({m.split(":")[0] for m in _ENTRY_RE.findall(log)})


def graph_list(path: Path) -> list[str]:
    """cpvs of a resolved-graph file (`cpv::repo` per line, tools/close_deps.py
    --list): unlike the printed merge list, it does not stop at a cycle."""
    return sorted({l.split("::")[0] for l in path.read_text().splitlines() if l.strip()})


def set_atoms(path: Path, profile_packages: Path | None = None) -> list[str]:
    """Atoms of a profile `packages` file ("*atom" lines) or of a set file
    (one atom per line; "@system" expands to the profile's "*" atoms)."""
    out = []
    for line in path.read_text().splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        if line.startswith("*"):
            out.append(line[1:])
        elif line == "@system":
            out += set_atoms(profile_packages or DEFAULT_PACKAGES)
        elif not line.startswith(("-", "@")) and path.name != "packages":
            out.append(line)
    return out


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--config-root", required=True, type=Path)
    src = ap.add_mutually_exclusive_group(required=True)
    src.add_argument("--log", type=Path, help="emerge --pretend log (its merge list "
                     "stops at the first dependency cycle)")
    src.add_argument("--graph", type=Path, help="resolved graph from tools/close_deps.py --list")
    ap.add_argument("--set", required=True, type=Path,
                    help="profile 'packages' file or a set file (repo/yoicore/sets/*)")
    ap.add_argument("--repo", type=Path, default=TOP / "repo" / "yoicore")
    ap.add_argument("--out", type=Path, help="write 'cp <- parent' lines here")
    args = ap.parse_args(argv)

    sys.path.insert(0, os.path.join(os.environ["PORTAGE_SRC"], "lib"))
    os.environ["PORTAGE_REPOSITORIES"] = (
        f"[DEFAULT]\nmain-repo = yoicore\n[yoicore]\nlocation = {args.repo}\n")
    os.environ["PORTAGE_CONFIGROOT"] = str(args.config_root)
    import portage  # noqa: E402
    from portage.dep import Atom, use_reduce  # noqa: E402
    from portage.versions import cpv_getkey  # noqa: E402

    settings = portage.config(config_root=str(args.config_root))
    portdb = portage.portdbapi(mysettings=settings)
    cpvs = graph_list(args.graph) if args.graph else merge_list(args.log.read_text())
    by_cp: dict[str, list[str]] = {}
    for cpv in cpvs:
        by_cp.setdefault(cpv_getkey(cpv), []).append(cpv)

    def flatten(node, acc):
        if isinstance(node, list):
            for x in node:
                flatten(x, acc)
        elif not node.blocker:
            acc.append(node.cp)

    def runtime_deps(cpv: str) -> list[str]:
        settings.setcpv(cpv, mydb=portdb)
        text = " ".join(portdb.aux_get(cpv, ["RDEPEND", "PDEPEND"]))
        tree = use_reduce(text, uselist=settings["PORTAGE_USE"].split(),
                          opconvert=True, token_class=Atom)
        out: list[str] = []

        def walk(t):
            for x in t:
                if isinstance(x, list) and x and x[0] == "||":
                    # first alternative fully present in the merge list,
                    # which is the one Portage chose
                    for alt in x[1:]:
                        got: list[str] = []
                        flatten(alt, got)
                        if got and all(cp in by_cp for cp in got):
                            out.extend(got)
                            break
                elif isinstance(x, list):
                    walk(x)
                elif not x.blocker:
                    out.append(x.cp)
        walk(tree)
        return out

    parent: dict[str, str] = {}
    todo = [(Atom(a).cp, "@set") for a in set_atoms(args.set)]
    while todo:
        cp, par = todo.pop(0)
        if cp in parent or cp not in by_cp:
            continue
        parent[cp] = par
        for cpv in by_cp[cp]:
            todo.extend((d, cp) for d in runtime_deps(cpv))

    def counted(cps):
        return sum(1 for cp in cps if not NOT_COUNTED.match(cp))

    print(f"build list (emptytree): {len(by_cp)} packages, {counted(by_cp)} counted")
    print(f"runtime closure:        {len(parent)} packages, {counted(parent)} counted")
    if args.out:
        args.out.write_text("".join(f"{cp} <- {parent[cp]}\n" for cp in sorted(parent)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
