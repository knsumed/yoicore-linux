#!/usr/bin/env python3
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Compare two builds of the same packages (roadmap §3.4, test plan U-REPRO).

Arguments are two GPKG files, or two PKGDIRs (packages are paired by
category/PF).  For each pair, the *image* (installed files) is compared
member by member: path, type, mode, owner, link target and SHA-256 of the
content.  Timestamps are reported separately and do not count as a
difference.  Metadata (build time, environment) is ignored: it always
differs.

Exit status: 0 all pairs identical, 1 at least one difference, 2 usage or
unpaired packages.
"""

from __future__ import annotations

import argparse
import hashlib
import io
import re
import shutil
import subprocess
import sys
import tarfile
from dataclasses import dataclass, field
from pathlib import Path

_IMAGE_RE = re.compile(r"(^|/)image\.tar(\.(gz|bz2|xz|zst|lz4))?$")


@dataclass
class Result:
    name: str
    differ: list[str] = field(default_factory=list)
    only_a: list[str] = field(default_factory=list)
    only_b: list[str] = field(default_factory=list)
    mtime_only: int = 0

    @property
    def identical(self) -> bool:
        return not (self.differ or self.only_a or self.only_b)


def _decompress(name: str, data: bytes) -> bytes:
    if name.endswith(".zst"):
        try:
            from compression import zstd  # Python >= 3.14
            return zstd.decompress(data)
        except ImportError:
            if not shutil.which("zstd"):
                raise SystemExit("zstd needed to read this binpkg (python < 3.14)")
            return subprocess.run(["zstd", "-dc"], input=data, capture_output=True,
                                  check=True).stdout
    if name.endswith(".lz4"):
        return subprocess.run(["lz4", "-dc"], input=data, capture_output=True, check=True).stdout
    return data  # tarfile handles gz/bz2/xz and plain tar itself


def image_tar(gpkg: Path) -> tarfile.TarFile:
    with tarfile.open(gpkg) as outer:
        for m in outer.getmembers():
            if _IMAGE_RE.search(m.name):
                data = outer.extractfile(m).read()
                return tarfile.open(fileobj=io.BytesIO(_decompress(m.name, data)))
    raise SystemExit(f"{gpkg}: no image.tar.* member (not a GPKG?)")


def summary(tf: tarfile.TarFile) -> dict[str, tuple]:
    out = {}
    for m in tf.getmembers():
        digest = None
        if m.isfile():
            digest = hashlib.sha256(tf.extractfile(m).read()).hexdigest()
        out[m.name] = ((m.type, m.mode, m.uid, m.gid, m.linkname, digest), m.mtime)
    return out


def compare(a: Path, b: Path, name: str | None = None) -> Result:
    sa, sb = summary(image_tar(a)), summary(image_tar(b))
    r = Result(name or a.name)
    r.only_a = sorted(set(sa) - set(sb))
    r.only_b = sorted(set(sb) - set(sa))
    for path in sorted(set(sa) & set(sb)):
        if sa[path][0] != sb[path][0]:
            r.differ.append(path)
        elif sa[path][1] != sb[path][1]:
            r.mtime_only += 1
    return r


def index(pkgdir: Path) -> dict[str, Path]:
    """category/PF -> newest GPKG (multi-instance names end in -N.gpkg.tar)."""
    out: dict[str, Path] = {}
    for p in sorted(pkgdir.rglob("*.gpkg.tar"), key=lambda p: p.stat().st_mtime):
        rel = p.relative_to(pkgdir).parts
        stem = p.name[: -len(".gpkg.tar")]
        if len(rel) == 3:  # cat/pn/pf-N.gpkg.tar
            stem = re.sub(r"-\d+$", "", stem)
        out[f"{rel[0]}/{stem}"] = p
    return out


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("a", type=Path)
    ap.add_argument("b", type=Path)
    ap.add_argument("-v", "--verbose", action="store_true", help="list differing files")
    args = ap.parse_args(argv)

    if args.a.is_dir() != args.b.is_dir():
        print("give two GPKG files or two PKGDIRs", file=sys.stderr)
        return 2
    if args.a.is_dir():
        ia, ib = index(args.a), index(args.b)
        unpaired = sorted(set(ia) ^ set(ib))
        pairs = [(k, ia[k], ib[k]) for k in sorted(set(ia) & set(ib))]
    else:
        unpaired, pairs = [], [(args.a.name, args.a, args.b)]

    results = [compare(pa, pb, name) for name, pa, pb in pairs]
    same = sum(r.identical for r in results)
    for r in results:
        state = "identical" if r.identical else (
            f"DIFFERENT ({len(r.differ)} files, {len(r.only_a)} only in A, {len(r.only_b)} only in B)")
        extra = f"; {r.mtime_only} mtime-only" if r.mtime_only else ""
        print(f"{r.name}: {state}{extra}")
        if args.verbose and not r.identical:
            for p in r.differ:
                print(f"    ~ {p}")
            for p in r.only_a:
                print(f"    - {p}")
            for p in r.only_b:
                print(f"    + {p}")
    for k in unpaired:
        print(f"{k}: present in one build only")
    print(f"bit-identical images: {same} / {len(results)}")
    if unpaired:
        return 2
    return 0 if same == len(results) else 1


if __name__ == "__main__":
    sys.exit(main())
