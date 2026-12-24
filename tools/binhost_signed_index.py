#!/usr/bin/env python3
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Index of the binpkgs of one binhost release after they were signed (C73).

gpkg-sign rewrites a binpkg, so its size and checksums change.  This writes the
Packages of DIR: only the files that changed, each under a new name
(X.gpkg.tar becomes X.signed.gpkg.tar and is renamed in DIR).  A new name
keeps the old file and its index entry valid until publish-binhost.sh has
uploaded the new ones and swapped the index.

Usage: binhost_signed_index.py PACKAGES DIR
  PACKAGES: the index of the release; DIR: its files, signed in place.
Prints the number of changed binpkgs.
Check: tools/tests/test_binhost_signed_index.py
"""

from __future__ import annotations

import hashlib
import sys
from pathlib import Path

from binhost_shards import blocks, field

SUFFIX = ".gpkg.tar"


def digests(path: Path) -> dict[str, str]:
    md5, sha1 = hashlib.md5(), hashlib.sha1()
    with path.open("rb") as f:
        while chunk := f.read(1 << 20):
            md5.update(chunk)
            sha1.update(chunk)
    return {"SIZE": str(path.stat().st_size), "MD5": md5.hexdigest(), "SHA1": sha1.hexdigest()}


def signed_index(index: str, files: Path) -> tuple[str, int]:
    header, entries = blocks(index)
    out = []
    for b in entries:
        name = field(b, "PATH")
        if not name.endswith(SUFFIX) or "/" in name:
            raise ValueError(f"unexpected PATH {name!r}")
        path = files / name
        if not path.is_file():  # replaced by a build while this ran
            continue
        new = digests(path)
        if new["SHA1"] == field(b, "SHA1"):
            continue
        new["PATH"] = name.removesuffix(SUFFIX) + ".signed" + SUFFIX
        path.rename(files / new["PATH"])
        out.append("\n".join(f"{k}: {new[k]}" if (k := ln.split(": ", 1)[0]) in new else ln
                             for ln in b.split("\n")))
    head = "\n".join(f"PACKAGES: {len(out)}" if ln.startswith("PACKAGES: ") else ln
                     for ln in header.split("\n"))
    return head + "\n\n" + "".join(b + "\n\n" for b in out), len(out)


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    text, count = signed_index(Path(sys.argv[1]).read_text(), Path(sys.argv[2]))
    (Path(sys.argv[2]) / "Packages").write_text(text)
    print(count)
