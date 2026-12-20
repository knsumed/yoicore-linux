#!/usr/bin/env python3
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""CRATES list and Manifest DIST lines of a Cargo.lock, for cargo ebuilds.

app-admin/yoi2 is built from `make dist` plus every crate of
yoi2/Cargo.lock (cargo.eclass fetches them from static.crates.io).  This
prints the CRATES variable for the ebuild and writes one DIST line per
crate into the package's Manifest.  Each crate is checked against the
sha256 that Cargo.lock records before its hashes go into the Manifest.

Usage: tools/cargo_crates.py [--check] CARGO_LOCK PKGDIR [CACHE_DIR]
  Crates are taken from CACHE_DIR (default ~/.cargo/registry/cache/*,
  then work/crates) or downloaded from static.crates.io into work/crates.
  --check  change nothing; exit 1 if the Manifest lacks a crate line.
"""

import glob
import hashlib
import os
import sys
import tomllib
import urllib.request
from pathlib import Path


def crates(lock: Path) -> list[tuple[str, str, str]]:
    """(name, version, sha256) of every crates.io package of the lock file."""
    data = tomllib.loads(lock.read_text())
    out = []
    for p in data.get("package", []):
        if p.get("source", "").startswith("registry+https://github.com/rust-lang/crates.io-index"):
            out.append((p["name"], p["version"], p["checksum"]))
    return sorted(out)


def find_crate(name: str, version: str, dirs: list[Path]) -> Path | None:
    for d in dirs:
        f = d / f"{name}-{version}.crate"
        if f.exists():
            return f
    return None


def fetch(name: str, version: str, dest: Path) -> Path:
    dest.mkdir(parents=True, exist_ok=True)
    out = dest / f"{name}-{version}.crate"
    url = f"https://static.crates.io/crates/{name}/{name}-{version}.crate"
    with urllib.request.urlopen(url, timeout=60) as r, open(out, "wb") as f:
        f.write(r.read())
    return out


def dist_line(path: Path, sha256: str) -> str:
    data = path.read_bytes()
    if hashlib.sha256(data).hexdigest() != sha256:
        raise SystemExit(f"{path}: sha256 differs from Cargo.lock")
    return (f"DIST {path.name} {len(data)} BLAKE2B {hashlib.blake2b(data).hexdigest()} "
            f"SHA512 {hashlib.sha512(data).hexdigest()}")


def crates_var(items: list[tuple[str, str, str]]) -> str:
    return 'CRATES="\n' + "".join(f"\t{n}@{v}\n" for n, v, _ in items) + '"'


def main(argv: list[str]) -> int:
    check = "--check" in argv
    args = [a for a in argv[1:] if a != "--check"]
    if len(args) not in (2, 3):
        print(__doc__, file=sys.stderr)
        return 2
    lock, pkgdir = Path(args[0]), Path(args[1])
    work = Path("work/crates")
    dirs = [Path(args[2])] if len(args) == 3 else [
        Path(d) for d in glob.glob(os.path.expanduser("~/.cargo/registry/cache/*"))]
    dirs.append(work)
    items = crates(lock)
    manifest = pkgdir / "Manifest"
    have = manifest.read_text().splitlines() if manifest.exists() else []
    if check:
        names = {line.split()[1] for line in have if line.startswith("DIST ")}
        missing = [f"{n}-{v}.crate" for n, v, _ in items if f"{n}-{v}.crate" not in names]
        for m in missing:
            print(f"{manifest}: no DIST line for {m}", file=sys.stderr)
        return 1 if missing else 0
    lines = []
    for n, v, sha in items:
        f = find_crate(n, v, dirs) or fetch(n, v, work)
        lines.append(dist_line(f, sha))
    keep = [l for l in have if not (l.startswith("DIST ") and l.split()[1].endswith(".crate"))]
    manifest.write_text("\n".join(sorted(keep + lines)) + "\n")
    print(crates_var(items))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
