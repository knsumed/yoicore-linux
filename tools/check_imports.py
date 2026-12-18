#!/usr/bin/env python3
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Check that repo/yoicore/IMPORTS matches the ebuilds in the repository.

Every ebuild that is not yoiCore's own (first line "# Copyright ... yoiCore-linux
contributors") must have a provenance line in IMPORTS, and every IMPORTS line must
name an ebuild that exists.  Exit status 1 and a list of problems otherwise.
"""

import sys
from pathlib import Path


def own_ebuild(path: Path) -> bool:
    with path.open(encoding="utf-8", errors="replace") as f:
        first = f.readline()
    return first.startswith("# Copyright") and "yoiCore-linux contributors" in first


def problems(repo: Path) -> list[str]:
    imports = set()
    for line in (repo / "IMPORTS").read_text().splitlines():
        if line.strip() and not line.startswith("#"):
            imports.add(line.split("\t")[0])
    ebuilds = {}
    for path in repo.glob("*/*/*.ebuild"):
        ebuilds[f"{path.parent.parent.name}/{path.stem}"] = path
    out = [f"IMPORTS line without ebuild: {cpv}" for cpv in sorted(imports - ebuilds.keys())]
    out += [f"ebuild without IMPORTS line: {cpv}" for cpv in sorted(ebuilds.keys() - imports)
            if not own_ebuild(ebuilds[cpv])]
    return out


def main(argv: list[str]) -> int:
    repo = Path(argv[1] if len(argv) > 1 else "repo/yoicore")
    found = problems(repo)
    for p in found:
        print(p)
    print(f"imports: {'ok' if not found else f'{len(found)} problem(s)'}")
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
