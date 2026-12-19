#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Turn a root with real /bin, /sbin and /usr/sbin into the merged-/usr layout.

The profile masks split-usr: /bin, /sbin and /usr/sbin must be links to
usr/bin, and /lib, /lib64 links into /usr (sys-apps/baselayout makes those).
baselayout only creates the bin links with USE=build, so a stage3 begun
without it has real directories.  This moves their entries into /usr/bin and
replaces each directory with a link, as Gentoo's merge-usr does.

Symbolic links are recreated so that they point at the same file as before.
An entry that exists in both places is dropped when both resolve to the same
file; any other clash stops the script before anything is changed.

Usage: merge-usr.py ROOT [--dry-run]
"""
import os
import sys
from pathlib import Path

LINKS = {"bin": "usr/bin", "sbin": "usr/bin", "usr/sbin": "bin"}


def resolve(root: Path, path: Path) -> Path:
    """Resolve path (inside root) as the system booted from root would."""
    todo = list(path.relative_to(root).parts)
    stack: list[str] = []
    hops = 0
    while todo:
        p = todo.pop(0)
        if p in ("", "."):
            continue
        if p == "..":
            if stack:
                stack.pop()
            continue
        cand = root.joinpath(*stack, p)
        if cand.is_symlink():
            hops += 1
            if hops > 40:
                raise RuntimeError(f"symlink loop at {cand}")
            target = os.readlink(cand)
            if target.startswith("/"):
                stack = []
            todo = target.split("/") + todo
        else:
            stack.append(p)
    return root.joinpath(*stack)


def merged(rel: str) -> str:
    """Where rel (relative to the root, normalised) lives once merged."""
    for src in ("usr/sbin", "bin", "sbin"):
        if rel == src or rel.startswith(src + "/"):
            return "usr/bin" + rel[len(src):]
    return rel


def link_target(root: Path, entry: Path, dest: Path) -> str:
    """The target for dest so that it names what entry named."""
    target = os.readlink(entry)
    if target.startswith("/"):
        rel = os.path.normpath(target.lstrip("/"))
    else:
        rel = os.path.normpath(os.path.join(str(entry.parent.relative_to(root)), target))
    return os.path.relpath(merged(rel), str(dest.parent.relative_to(root)))


def plan(root: Path):
    ubin = root / "usr/bin"
    moves, drops, clashes = [], [], []
    for src, _ in LINKS.items():
        d = root / src
        if d.is_symlink() or not d.is_dir():
            continue
        for entry in sorted(d.iterdir()):
            dest = ubin / entry.name
            if not (dest.exists() or dest.is_symlink()):
                moves.append((entry, dest))
                continue
            if resolve(root, entry) == resolve(root, dest):
                drops.append(entry)
            else:
                clashes.append((entry, dest))
    return moves, drops, clashes


def main(argv: list[str]) -> int:
    if not argv or argv[0] in ("-h", "--help"):
        print(__doc__)
        return 2
    root = Path(argv[0]).resolve()
    dry = "--dry-run" in argv[1:]
    moves, drops, clashes = plan(root)
    if clashes:
        for a, b in clashes:
            print(f"clash: /{a.relative_to(root)} and /{b.relative_to(root)}", file=sys.stderr)
        return 1
    for entry, dest in moves:
        rel = f"/{entry.relative_to(root)} -> /{dest.relative_to(root)}"
        if dry:
            print("move", rel)
            continue
        if entry.is_symlink():
            os.symlink(link_target(root, entry, dest), dest)
            entry.unlink()
        else:
            os.rename(entry, dest)
    for entry in drops:
        if dry:
            print("drop", f"/{entry.relative_to(root)}")
        else:
            entry.unlink() if entry.is_symlink() or not entry.is_dir() else entry.rmdir()
    for src, link in LINKS.items():
        d = root / src
        if d.is_symlink() or not d.is_dir():
            continue
        if dry:
            print("link", f"/{src} -> {link}")
        else:
            d.rmdir()
            os.symlink(link, d)
    print(f"merge-usr: {len(moves)} moved, {len(drops)} duplicates dropped")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
