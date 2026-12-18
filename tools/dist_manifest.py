#!/usr/bin/env python3
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Write the DIST line of a source archive into package Manifests.

yoiCore's own packages (app-admin/yoi, app-admin/yoi-installer) are built
from `make dist` (yoicore-linux-<version>.tar.gz).  This writes the archive's
size and BLAKE2B/SHA512 hashes into each package's thin Manifest, replacing
an older line for the same file and keeping the other lines.

Usage: tools/dist_manifest.py ARCHIVE PKGDIR...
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


def main(argv: list[str]) -> int:
    if len(argv) < 2:
        print(__doc__.strip().splitlines()[-1], file=sys.stderr)
        return 2
    line = dist_line(Path(argv[0]))
    for d in argv[1:]:
        update_manifest(Path(d), line)
        print(f"{d}/Manifest: {line.split()[1]} {line.split()[2]} bytes")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
