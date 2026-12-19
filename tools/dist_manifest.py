#!/usr/bin/env python3
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Write the DIST line of a source archive into package Manifests.

yoiCore's own packages (app-admin/yoi, app-admin/yoi-installer) are built
from `make dist` (yoicore-linux-<version>.tar.gz).  This writes the archive's
size and BLAKE2B/SHA512 hashes into each package's thin Manifest, replacing
an older line for the same file and keeping the other lines.

Usage: tools/dist_manifest.py [--check] ARCHIVE PKGDIR...
  --check  change nothing; exit 1 if a Manifest does not match the archive
"""

import hashlib
import sys
from pathlib import Path


def dist_line(archive: Path) -> str:
    b2, s5 = hashlib.blake2b(), hashlib.sha512()
    with archive.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            b2.update(chunk)
            s5.update(chunk)
    return (f"DIST {archive.name} {archive.stat().st_size} "
            f"BLAKE2B {b2.hexdigest()} SHA512 {s5.hexdigest()}")


def update_manifest(pkgdir: Path, line: str) -> None:
    manifest = pkgdir / "Manifest"
    name = line.split()[1]
    lines = manifest.read_text().splitlines() if manifest.exists() else []
    lines = [l for l in lines if not (l.startswith("DIST ") and l.split()[1] == name)]
    manifest.write_text("\n".join(sorted(lines + [line])) + "\n")


def manifest_matches(pkgdir: Path, line: str) -> bool:
    manifest = pkgdir / "Manifest"
    return manifest.exists() and line in manifest.read_text().splitlines()


def main(argv: list[str]) -> int:
    check = bool(argv) and argv[0] == "--check"
    if check:
        argv = argv[1:]
    if len(argv) < 2:
        print(__doc__.strip().splitlines()[-2], file=sys.stderr)
        return 2
    line = dist_line(Path(argv[0]))
    if check:
        stale = [d for d in argv[1:] if not manifest_matches(Path(d), line)]
        for d in stale:
            print(f"{d}/Manifest: stale DIST {line.split()[1]} (run `make manifest`)",
                  file=sys.stderr)
        return 1 if stale else 0
    for d in argv[1:]:
        update_manifest(Path(d), line)
        print(f"{d}/Manifest: {line.split()[1]} {line.split()[2]} bytes")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
