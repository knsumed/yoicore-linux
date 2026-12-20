#!/usr/bin/env python3
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Lay out a Portage PKGDIR as a flat binhost (architecture C54).

A GitHub release holds files without directories, so every binpkg gets a flat
asset name and the Packages index points at it with its PATH field: Portage
downloads <sync-uri>/<PATH> (bintree.gettbz2, BinpkgFetcher).

Usage: binhost_flat.py PKGDIR OUTDIR
  OUTDIR gets Packages (rewritten) and one symlink per binpkg, named as the
  asset will be.  Exit 1 when a PATH is missing or two packages collide.
Check: tools/tests/test_binhost_flat.py
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

# GitHub keeps letters, digits, ".", "-" and "_" in asset names.
_UNSAFE = re.compile(r"[^A-Za-z0-9._-]")


def flat_name(path: str) -> str:
    return _UNSAFE.sub("_", path.strip("/").replace("/", "__"))


def flatten(index: str) -> tuple[str, dict[str, str]]:
    """Return (new index, {asset name: original PATH})."""
    blocks = index.strip("\n").split("\n\n")
    out, assets = [blocks[0]], {}
    for block in blocks[1:]:
        lines = block.split("\n")
        paths = [ln for ln in lines if ln.startswith("PATH: ")]
        if not paths:
            cpv = next((ln[5:] for ln in lines if ln.startswith("CPV: ")), "?")
            raise ValueError(f"no PATH for {cpv}")
        path = paths[0][6:]
        name = flat_name(path)
        if name in assets:
            raise ValueError(f"asset name collision: {name}")
        assets[name] = path
        out.append("\n".join(f"PATH: {name}" if ln.startswith("PATH: ") else ln for ln in lines))
    # The header must not name a base URI: Portage would use it instead of sync-uri.
    out[0] = "\n".join(ln for ln in out[0].split("\n") if not ln.startswith("URI: "))
    return "\n\n".join(out) + "\n\n", assets


def main(argv: list[str]) -> int:
    if len(argv) != 3:
        print(__doc__.split("\n\n")[2], file=sys.stderr)
        return 2
    pkgdir, outdir = Path(argv[1]), Path(argv[2])
    try:
        index, assets = flatten((pkgdir / "Packages").read_text())
    except (OSError, ValueError) as exc:
        print(f"binhost_flat: {exc}", file=sys.stderr)
        return 1
    outdir.mkdir(parents=True, exist_ok=True)
    for name, path in assets.items():
        src = pkgdir / path
        if not src.is_file():
            print(f"binhost_flat: missing {src}", file=sys.stderr)
            return 1
        (outdir / name).unlink(missing_ok=True)
        (outdir / name).symlink_to(src.resolve())
    (outdir / "Packages").write_text(index)
    print(f"{len(assets)} binpkgs")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
