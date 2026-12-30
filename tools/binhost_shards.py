#!/usr/bin/env python3
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Merge a PKGDIR into the binhost, which is split over several releases (C54).

A GitHub release holds at most 1000 assets, so the binhost is a list of
releases ("shards"), each with its own Packages index and binpkgs; clients list
them all in binrepos.conf.  This tool merges the local PKGDIR into the current
shard indexes (each names its release, YOI_RELEASE, and has a later TIMESTAMP
than the one it replaces: yoi 2 checks both under the signature, C75):
  - a local package replaces the remote one with the same CP and SLOT, in that
    package's shard (its old asset is deleted when its name changes), or in
    another one when that release has no room for both files meanwhile;
  - a new package goes to the first shard with room;
  - a local file whose name the binhost already uses for other contents gets a
    name of its own, so the published index stays true until it is replaced;
  - remote packages the PKGDIR does not have are kept (other builds made them),
    but those whose recipe is gone from the main branch are deleted, unless a
    package that stays needs them (it could no longer be installed);
  - an entry without a description gets the one of its recipe (DESC, for
    `yoi search`): Portage does not write it.

Usage: binhost_shards.py [--keep-published] [--current=FILE] PKGDIR REMOTEDIR OUTDIR SHARD...
  --keep-published: a local build equivalent to the published one does not
  replace it (parallel chains build the same package; the others still have the
  published file in their index).
  --current=FILE: the ebuilds of the main branch, one CPV per line.  A build job
  works on the recipes it started with and may publish days later: what main
  has wins, then the higher version, then the newer build.
  REMOTEDIR/<shard>/Packages: current index of each shard (missing = empty).
  OUTDIR/<shard>/: the new Packages plus a symlink per local binpkg it lists;
  OUTDIR/<shard>.delete: asset names to delete from that shard.
Check: tools/tests/test_binhost_shards.py
"""

from __future__ import annotations

import re
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from binhost_flat import flatten  # noqa: E402
from import_gentoo import _cmp_key as version_key  # noqa: E402

VERSION = re.compile(r"-[0-9][^-]*(-r[0-9]+)?$")
RECIPES = Path(__file__).resolve().parents[1] / "repo/yoicore"
# 1000 assets per release, up to six of them Packages, Packages.asc, their
# successors (.new), Packages.sums and Packages.tar.zst; keep a margin.
ROOM = 990
# Binpkgs a release can hold while new files are there and the old ones still are.
PEAK = 994
# GitHub refuses a file of 2 GiB, and with it the whole publication.
MAX_SIZE = 2**31


def blocks(index: str) -> tuple[str, list[str]]:
    parts = [b for b in index.strip("\n").split("\n\n") if b.strip()]
    if not parts:
        return "", []
    return parts[0], parts[1:]


def field(block: str, key: str) -> str:
    for ln in block.split("\n"):
        if ln.startswith(key + ": "):
            return ln[len(key) + 2:]
    return ""


def key(block: str) -> tuple[str, str]:
    """(CP, SLOT without subslot): one version per package and slot (C43)."""
    cpv = field(block, "CPV")
    cat, pf = cpv.split("/", 1)
    # PF = PN-PV[-rN]: PV starts at the last "-<digit>" that is not -rN.
    parts = pf.split("-")
    i = len(parts) - 1
    if parts[i].startswith("r") and parts[i][1:].isdigit():
        i -= 1
    pn = "-".join(parts[:i])
    return f"{cat}/{pn}", (field(block, "SLOT") or "0").split("/")[0]


def descriptions(repo: Path) -> dict[str, str]:
    """{CP: DESCRIPTION} of the recipes that have a plain one."""
    out = {}
    for f in repo.glob("*/*/*.ebuild"):
        m = re.search(r"""^[ \t]*DESCRIPTION=(["'])(.*?)(?<!\\)\1""", f.read_text(errors="replace"), re.M | re.S)
        if m and not re.search(r"(?<!\\)[$`]", m[2]):
            out[f"{f.parts[-3]}/{f.parts[-2]}"] = " ".join(re.sub(r"\\(.)", r"\1", m[2]).split())
    return out


def described(block: str, texts: dict[str, str]) -> str:
    text = texts.get(key(block)[0])
    if not text or field(block, "DESC") == text:
        return block
    block = re.sub(r"^DESC: .*\n", "", block, flags=re.M)
    return re.sub(r"^CPV: .*", lambda m: f"{m[0]}\nDESC: {text}", block, count=1, flags=re.M)


def needs(block: str) -> set[str]:
    """The CPs its RDEPEND, PDEPEND and IDEPEND name, those of a choice too."""
    out = set()
    for atom in " ".join(field(block, k) for k in ("RDEPEND", "PDEPEND", "IDEPEND")).split():
        if "/" in atom and atom[0] != "!":
            cp = re.split(r"[:\[]", atom.lstrip("<>=~"))[0]
            out.add(VERSION.sub("", cp) if atom[0] in "<>=~" else cp)
    return out


def same_build(a: str, b: str) -> bool:
    return all(field(a, k) == field(b, k)
               for k in ("CPV", "USE", "SLOT", "DEPEND", "RDEPEND", "PDEPEND", "PROVIDES", "REQUIRES"))


def own_names(local: str, assets: dict[str, str], remote: dict[str, str]) -> tuple[str, dict[str, str]]:
    """(LOCAL, ASSETS) without names that a release has for another file."""
    def sums(b):
        return tuple(field(b, k) for k in ("SIZE", "MD5", "SHA1"))

    published = [b for text in remote.values() for b in blocks(text)[1]]
    taken = {field(b, "PATH"): sums(b) for b in published}
    # Published under such a name before, from the same PKGDIR: not once more.
    known = {(field(b, "CPV"), sums(b)): field(b, "PATH") for b in published if field(b, "SHA1")}
    header, entries = blocks(local)
    out, names = [header], dict(assets)
    for b in entries:
        name, new = field(b, "PATH"), field(b, "PATH")
        if (same := known.get((field(b, "CPV"), sums(b)))) and taken.get(name) != sums(b) and same not in names:
            new = same
        elif name in taken and taken[name] != sums(b):
            stem = name.removesuffix(".gpkg.tar")
            # sign-binhost.yml knows the files it signed by this ending.
            end = ".signed" if stem.endswith(".signed") else ""
            new = f"{stem.removesuffix(end)}.{field(b, 'SHA1')[:12]}{end}.gpkg.tar"
        if new != name:
            if new in names:
                raise ValueError(f"asset name collision: {new}")
            names[new] = names.pop(name)
            b = re.sub(r"^PATH: .*", f"PATH: {new}", b, count=1, flags=re.M)
        out.append(b)
    return "".join(b + "\n\n" for b in out), names


def merge(local: str, remote: dict[str, str], shards: list[str], keep_published: bool = False,
          current: frozenset[str] = frozenset(), texts: dict[str, str] = {}):
    """Return ({shard: index text}, {shard: [assets to upload]}, {shard: [assets to delete]}).

    Per CP and SLOT one build is kept: of a version in `current`, else of the
    highest, and of that the newest (BUILD_TIME, local first on a tie); every other remote build of it is deleted (binpkg-multi-instance
    leaves several builds of one version in a PKGDIR)."""
    def rank(c):
        cpv = field(c[2], "CPV")
        return cpv in current, version_key(cpv.removeprefix(key(c[2])[0] + "-")), c[0], c[1]

    header, local_blocks = blocks(local)
    for b in [b for b in local_blocks if int(field(b, "SIZE") or 0) >= MAX_SIZE]:
        print(f"too big for a release, not published: {field(b, 'CPV')}", file=sys.stderr)
        local_blocks.remove(b)
    cands: dict[tuple[str, str], list[tuple[int, int, str, str | None]]] = {}
    for s in shards:
        for b in blocks(remote.get(s, ""))[1]:
            cands.setdefault(key(b), []).append((int(field(b, "BUILD_TIME") or 0), 0, b, s))
    for b in local_blocks:
        cands.setdefault(key(b), []).append((int(field(b, "BUILD_TIME") or 0), 1, b, None))
    entries: dict[str, dict[tuple[str, str], str]] = {s: {} for s in shards}
    recipes = {VERSION.sub("", cpv) for cpv in current}
    gone = {k for k in cands if current and k[0] not in recipes}
    todo = cands.keys() - gone if gone else set()
    while todo:
        needed = set().union(*(needs(max(cands[k], key=rank)[2]) for k in todo))
        todo = {k for k in gone if k[0] in needed}
        for k in sorted(todo):
            print(f"no recipe, but still needed, so kept: {k[0]}", file=sys.stderr)
        gone -= todo
    uploads: dict[str, list[str]] = {s: [] for s in shards}
    deletes: dict[str, list[str]] = {s: [] for s in shards}
    held = {s: {field(b, "PATH") for b in blocks(remote.get(s, ""))[1]} for s in shards}

    def put(k, best, home):
        entries[home][k] = best[2]
        if best[3] is None:
            uploads[home].append(field(best[2], "PATH"))
            held[home].add(field(best[2], "PATH"))
        for c in cands[k]:
            if c[3] is not None and (c[3], field(c[2], "PATH")) != (home, field(best[2], "PATH")):
                deletes[c[3]].append(field(c[2], "PATH"))

    # Keys already on the binhost first, so new ones only take the room left.
    homeless = []
    for k in gone:
        for c in cands[k]:
            if c[3] is not None:
                deletes[c[3]].append(field(c[2], "PATH"))
    for k in sorted(cands.keys() - gone):
        best = max(cands[k], key=rank)
        if keep_published and best[3] is None:
            best = next((c for c in cands[k] if c[3] is not None and same_build(c[2], best[2])), best)
        home = best[3] or next((c[3] for c in cands[k] if c[3] is not None), None)
        if home is None or (best[3] is None and len(held[home] | {field(best[2], "PATH")}) > PEAK):
            homeless.append((k, best))
        else:
            put(k, best, home)
    for k, best in homeless:
        home = next((x for x in shards if len(entries[x]) < ROOM and len(held[x]) < PEAK), None)
        if home is None:
            raise ValueError(f"no room for {field(best[2], 'CPV')}: add a shard to binrepos.conf")
        put(k, best, home)
    out = {}
    for s in shards:
        # The header of the build machine, except what is about this index.
        before = int(field(blocks(remote.get(s, ""))[0], "TIMESTAMP") or 0)
        own = {"PACKAGES": len(entries[s]), "TIMESTAMP": max(int(time.time()), before + 1), "YOI_RELEASE": s}
        head = [ln for ln in header.split("\n") if ln.split(": ", 1)[0] not in own]
        out[s] = "\n".join(head + [f"{k}: {v}" for k, v in own.items()]) + "\n\n" + "".join(described(entries[s][k], texts) + "\n\n" for k in sorted(entries[s]))
    return out, uploads, deletes


def main(argv: list[str]) -> int:
    keep = "--keep-published" in argv
    lists = [a.split("=", 1)[1] for a in argv if a.startswith("--current=")]
    argv = [a for a in argv if not a.startswith("--")]
    if len(argv) < 5:
        print(__doc__.split("\n\n")[3], file=sys.stderr)
        return 2
    pkgdir, remotedir, outdir, shards = Path(argv[1]), Path(argv[2]), Path(argv[3]), argv[4:]
    try:
        current = frozenset(cpv for f in lists for cpv in Path(f).read_text().split())
        local, assets = flatten((pkgdir / "Packages").read_text())
        remote = {s: (remotedir / s / "Packages").read_text()
                  for s in shards if (remotedir / s / "Packages").is_file()}
        local, assets = own_names(local, assets, remote)
        index, uploads, deletes = merge(local, remote, shards, keep, current, descriptions(RECIPES))
    except (OSError, ValueError) as exc:
        print(f"binhost_shards: {exc}", file=sys.stderr)
        return 1
    for s in shards:
        d = outdir / s
        d.mkdir(parents=True, exist_ok=True)
        for name in uploads[s]:
            src = pkgdir / assets[name]
            if not src.is_file():
                print(f"binhost_shards: missing {src}", file=sys.stderr)
                return 1
            (d / name).unlink(missing_ok=True)
            (d / name).symlink_to(src.resolve())
        (d / "Packages").write_text(index[s])
        (outdir / f"{s}.delete").write_text("".join(n + "\n" for n in deletes[s]))
        print(f"{s}: {index[s].count(chr(10) + 'CPV: ')} packages, {len(uploads[s])} local")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
