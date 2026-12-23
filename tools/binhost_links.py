#!/usr/bin/env python3
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Find binary packages that link to a library no declared dependency brings.

Such a package breaks on a system that installs only binaries.  Compares
REQUIRES and PROVIDES (sonames) of the binhost's indexes with the closure of
RDEPEND and PDEPEND; what @system brings counts as always there.

Usage: binhost_links.py SYSTEM-PACKAGES INDEX...   (profiles/yoicore/amd64/packages)
Prints "package soname provider", one per line; exit status 1 if there are any.
"""
import collections
import re
import sys

VERSION = r"-\d[\w.*]*(?:-r\d+)?"
ATOM = re.compile(
    rf"(?<![!\w/])[<>=~]*([a-z0-9]+(?:-[a-z0-9]+)*/[\w+.-]+?)(?:{VERSION})?(?=[:\[\s]|$)"
)


def sonames(value: str) -> set[str]:
    """Sonames of the x86_64 category ("x86_64: a b x86_32: c")."""
    found, category = set(), ""
    for token in value.split():
        if token.endswith(":"):
            category = token[:-1]
        elif category == "x86_64":
            found.add(token)
    return found


def parse(text: str) -> dict[str, dict[str, str]]:
    """Newest build of each package and slot."""
    best: dict = {}
    for block in text.split("\n\n"):
        entry = dict(line.split(": ", 1) for line in block.split("\n") if ": " in line)
        if "CPV" not in entry:
            continue
        entry["CP"] = re.sub(VERSION + "$", "", entry["CPV"])
        key = entry["CP"], entry.get("SLOT", "0").split("/")[0]
        if key not in best or int(entry.get("BUILD_TIME", 0)) > int(best[key].get("BUILD_TIME", 0)):
            best[key] = entry
    return best


def undeclared(text: str, system: set[str]) -> list[tuple[str, str, str]]:
    packages = parse(text).values()
    provides, needs = collections.defaultdict(set), collections.defaultdict(set)
    for entry in packages:
        for soname in sonames(entry.get("PROVIDES", "")):
            provides[soname].add(entry["CP"])
        needs[entry["CP"]] |= set(ATOM.findall(entry.get("RDEPEND", "") + " " + entry.get("PDEPEND", "")))

    def closure(start: set[str]) -> set[str]:
        seen, todo = set(start), list(start)
        while todo:
            new = needs.get(todo.pop(), set()) - seen
            seen |= new
            todo.extend(new)
        return seen

    base, found = closure(system), []
    for entry in packages:
        wanted = [s for s in sonames(entry.get("REQUIRES", "")) if s in provides and not provides[s] & base]
        have = closure({entry["CP"]}) if wanted else set()
        found += [(entry["CP"], s, min(provides[s])) for s in wanted if not provides[s] & have]
    return sorted(found)


def main() -> int:
    with open(sys.argv[1], encoding="utf-8") as file:
        system = set(ATOM.findall(re.sub(r"(?m)#.*|^\*", "", file.read())))
    text = ""
    for name in sys.argv[2:]:
        with open(name, encoding="utf-8", errors="replace") as file:
            text += file.read() + "\n\n"
    found = undeclared(text, system)
    for line in found:
        print(*line)
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
