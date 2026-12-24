#!/usr/bin/env python3
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Find binary packages whose dependencies the binhost cannot satisfy.

A binary-only system cannot install them.  Checks RDEPEND, PDEPEND and
IDEPEND (versions, slots, USE) of the binhost's indexes against what the same
indexes offer.  Needs Portage's Python modules.

With --repo, also finds the packages built with other USE flags than the
profile asks for now: a binary-only system refuses them, they need a rebuild.
Flags added to or removed from a recipe since are not seen.

Usage: binhost_deps.py [--repo repo/yoicore] INDEX...
Prints "dependency <- packages" and "package +missing -extra", one per line;
exit status 1 if there are any.
"""
import argparse
import collections
import sys
import tempfile
from pathlib import Path

import portage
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


def other_use(text: str, repo: Path) -> dict[str, list[str]]:
    """Flags in which a binary package differs from the profile."""
    repo, result = repo.resolve(), {}
    with tempfile.TemporaryDirectory() as root:
        (Path(root) / "etc/portage").mkdir(parents=True)
        (Path(root) / "etc/portage/make.profile").symlink_to(repo / "profiles/yoicore/amd64")
        name = (repo / "profiles/repo_name").read_text().strip()
        repos = f"[DEFAULT]\nmain-repo = {name}\n[{name}]\nlocation = {repo}\n"
        settings = portage.config(config_root=root, eprefix="", env={"PORTAGE_REPOSITORIES": repos})
        for entry in parse(text).values():
            metadata = {key: entry.get(key, "") for key in ("IUSE", "KEYWORDS", "RESTRICT", "PROPERTIES")}
            metadata.update(SLOT=entry.get("SLOT", "0"), EAPI=entry.get("EAPI", "8"), repository=name)
            settings.setcpv(_pkg_str(entry["CPV"], metadata=metadata, settings=settings), mydb=metadata)
            iuse = {flag.lstrip("+-") for flag in metadata["IUSE"].split()}
            asked, built = (iuse & set(use.split()) for use in (settings["PORTAGE_USE"], entry.get("USE", "")))
            if asked != built:
                result[entry["CPV"]] = [
                    *(f"+{f}" for f in sorted(asked - built)),
                    *(f"-{f}" for f in sorted(built - asked)),
                ]
    return result


def main() -> int:
    parser = argparse.ArgumentParser(description="Find packages a binary-only system cannot install.")
    parser.add_argument("--repo", type=Path, help="recipes whose profile gives the USE flags")
    parser.add_argument("index", nargs="+")
    args = parser.parse_args()
    text = ""
    for name in args.index:
        with open(name, encoding="utf-8", errors="replace") as file:
            text += file.read() + "\n\n"
    found = unsatisfied(text)
    for atom, users in sorted(found.items()):
        print(atom, "<-", *sorted(users))
    refused = other_use(text, args.repo) if args.repo else {}
    for cpv, flags in sorted(refused.items()):
        print(cpv, *flags)
    return 1 if found or refused else 0


if __name__ == "__main__":
    sys.exit(main())
