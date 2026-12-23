#!/usr/bin/env python3
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Find binary packages whose dependencies the binhost cannot satisfy.

A binary-only system cannot install them.  Checks RDEPEND, PDEPEND and
IDEPEND (versions, slots, USE) of the binhost's indexes against what the same
indexes offer.  Needs Portage's Python modules.

Usage: binhost_deps.py INDEX...
Prints "dependency <- packages", one per line; exit status 1 if there are any.
"""
import collections
import sys

from binhost_links import parse
from portage.dep import Atom, match_from_list, use_reduce
from portage.versions import _pkg_str


def unsatisfied(text: str) -> dict[str, set[str]]:
    packages = parse(text).values()
    offered = collections.defaultdict(list)
    for entry in packages:
        cpv = _pkg_str(entry["CPV"], slot=entry.get("SLOT", "0"), repo="yoicore")
        iuse = {flag.lstrip("+-") for flag in entry.get("IUSE", "").split()}
        offered[entry["CP"]].append((cpv, set(entry.get("USE", "").split()), iuse))

    def flags_fit(use, on, iuse) -> bool:
        # flag(+) and flag(-): the default when the package has no such flag.
        fits = all(f in on or (f not in iuse and f in use.missing_enabled) for f in use.enabled)
        return fits and not any(f in on or (f not in iuse and f in use.missing_enabled) for f in use.disabled)

    def satisfied(atom) -> bool:
        return any(
            match_from_list(atom.without_use, [cpv]) and (not atom.use or flags_fit(atom.use, on, iuse))
            for cpv, on, iuse in offered.get(atom.cp, ())
        )

    def missing(tokens: list) -> list[str]:
        found, todo = [], iter(tokens)
        for token in todo:
            if token == "||":
                choices = [missing(c if isinstance(c, list) else [c]) for c in next(todo)]
                if choices and all(choices):
                    found += min(choices, key=len)
            elif isinstance(token, list):
                found += missing(token)
            elif not token.blocker and not satisfied(token):
                found.append(str(token))
        return found

    result = collections.defaultdict(set)
    for entry in packages:
        for key in ("RDEPEND", "PDEPEND", "IDEPEND"):
            tokens = use_reduce(entry.get(key, ""), uselist=entry.get("USE", "").split(), eapi="8", token_class=Atom)
            for atom in missing(tokens):
                result[atom].add(entry["CP"])
    return result


def main() -> int:
    text = ""
    for name in sys.argv[1:]:
        with open(name, encoding="utf-8", errors="replace") as file:
            text += file.read() + "\n\n"
    found = unsatisfied(text)
    for atom, users in sorted(found.items()):
        print(atom, "<-", *sorted(users))
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
