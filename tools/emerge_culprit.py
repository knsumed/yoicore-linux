#!/usr/bin/env python3
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Name the member of a set that makes emerge refuse the whole set.

One package whose pkg_pretend fails, that blocks another one, that is part of a
dependency cycle or that needs a package already set aside, stops emerge before
it builds anything.  Reads the emerge output on stdin and prints the
packages of SETFILE to set aside (nothing when the failure is another one).
"""
import re
import sys

ANSI = re.compile(r"\x1b\[[0-9;]*[mK]")
PRETEND = re.compile(r"ERROR: (\S+?)::\S+ failed \(pretend phase\)")
BLOCK = re.compile(r'^\[blocks B\s*\]\s+\S+ \("(\S+)" is (?:soft|hard) blocking (.+)\)')

CYCLE = re.compile(r"^\s*\((\S+?)(?::\S*)?, ebuild scheduled for merge\)")
NEEDED = re.compile(r'^\(dependency required by "([^"@]+)" \[(?:ebuild|binary)\]\)')


def package(atom):
    atom = re.sub(r"[:\[].*", "", atom.strip().lstrip("!<>=~"))
    return re.sub(r"-\d[^/]*$", "", atom)


def culprits(output, members):
    lines = ANSI.sub("", output).splitlines()
    pretend = [package(m[1]) for m in map(PRETEND.search, lines) if m]
    if pretend:
        return sorted(set(pretend))
    for m in filter(None, map(BLOCK.match, lines)):
        # Only one side: without it the other one can be installed.
        for side in [*m[2].split(", "), m[1]]:
            if package(side) in members:
                return [package(side)]
    # In both cases the last member named is the one that asked for the rest.
    text = "\n".join(lines)
    if "circular dependencies:" in text:
        after = text.split("circular dependencies:")[-1].splitlines()
        named = [package(m[1]) for m in map(CYCLE.match, after) if m]
    elif "masked by: exclude option" in text:
        after = text.split("masked by: exclude option")[-1].splitlines()
        named = [package(m[1]) for m in map(NEEDED.match, after) if m]
    else:
        return []
    return [p for p in named if p in members][-1:]


if __name__ == "__main__":
    with open(sys.argv[1], encoding="utf-8") as f:
        wanted = {package(line) for line in f if line.strip() and line[0] != "#"}
    print(*culprits(sys.stdin.read(), wanted))
