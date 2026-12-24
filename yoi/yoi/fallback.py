# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Compiler-flag fallback ladder (architecture §5.3, test plan U-YOI-7).

When a merge fails, Portage keeps the remaining merge list in mtimedb
("resume" entry), with the package that failed at its head.  yoi reads that
list instead of parsing emerge's output, assigns the next fallback step to
the failed package in /etc/portage/package.env/yoi-fallback, and resumes.
emerge.log tells a build that failed from a download that did.

    step 0   profile / `yoi setup` flags (e.g. -march=x86-64-v3), Clang
    step 1   -march=x86-64 -O2, Clang
    step 2   step 1 + GCC instead of Clang
    step 3   give up (exit code 4)
"""

from __future__ import annotations

import json
import re
from dataclasses import dataclass
from pathlib import Path

MAX_STEP = 2

# shortcut: with another EMERGE_LOG_DIR no build is seen and the ladder stays off;
# ask Portage for the directory if somebody needs both.
EMERGE_LOG = Path("/var/log/emerge.log")
MERGE_STARTED = " >>> emerge ("

ENV_FILES = {
    1: (
        "# yoi fallback step 1: generic x86-64 baseline, Clang (architecture §5.3)\n"
        'CFLAGS="-march=x86-64 -mtune=generic -O2 -pipe"\n'
        'CXXFLAGS="${CFLAGS}"\n'
        'FCFLAGS="${CFLAGS}"\n'
        'FFLAGS="${CFLAGS}"\n'
    ),
    2: (
        "# yoi fallback step 2: generic x86-64 baseline, GCC (architecture §5.3)\n"
        'CFLAGS="-march=x86-64 -mtune=generic -O2 -pipe"\n'
        'CXXFLAGS="${CFLAGS}"\n'
        'FCFLAGS="${CFLAGS}"\n'
        'FFLAGS="${CFLAGS}"\n'
        'CC="gcc"\nCXX="g++"\nCPP="gcc -E"\n'
        'LD="ld"\nAR="ar"\nNM="nm"\nRANLIB="ranlib"\n'
        'STRIP="strip"\nOBJCOPY="objcopy"\nOBJDUMP="objdump"\nREADELF="readelf"\n'
    ),
}

_CPV_RE = re.compile(r"^(?P<cp>[\w+.-]+/[\w+-]+)-\d[^-]*(?:-r\d+)?$")
_ENTRY_RE = re.compile(r"^(?P<cp>\S+)\s+yoi-fallback-(?P<step>\d)\.conf\s*$")


@dataclass(frozen=True)
class Paths:
    """Filesystem locations, relative to EROOT (overridable in tests)."""

    eroot: Path = Path("/")

    @property
    def mtimedb(self) -> Path:
        return self.eroot / "var/cache/edb/mtimedb"

    @property
    def package_env(self) -> Path:
        return self.eroot / "etc/portage/package.env/yoi-fallback"

    @property
    def env_dir(self) -> Path:
        return self.eroot / "etc/portage/env"


def cpv_to_cp(cpv: str) -> str:
    m = _CPV_RE.match(cpv)
    if not m:
        raise ValueError(f"not a cpv: {cpv}")
    return m.group("cp")


def resume_head(paths: Paths) -> str | None:
    """cpv at the head of Portage's resume list, if it is built from source.
    A binary package that failed has nothing to gain from other compiler flags."""
    try:
        data = json.loads(paths.mtimedb.read_text())
    except (OSError, ValueError):
        return None
    resume = data.get("resume") or {}
    mergelist = resume.get("mergelist") or []
    for entry in mergelist:
        # entries look like ["ebuild", "/", "cat/pkg-1.0", "merge"]
        if isinstance(entry, list) and len(entry) >= 4 and entry[3] == "merge":
            return entry[2] if entry[0] == "ebuild" else None
    return None


def log_size() -> int:
    try:
        return EMERGE_LOG.stat().st_size
    except OSError:
        return 0


def log_since(size: int) -> str:
    """What emerge has logged since the log had this size."""
    try:
        with EMERGE_LOG.open("rb") as f:
            f.seek(size)
            return f.read().decode(errors="replace")
    except OSError:
        return ""


def failed_build(paths: Paths, log: str) -> str | None:
    """cpv of the package whose build failed, None after any other failure.
    emerge logs "Compiling" after the download and "Merging" after the build."""
    head = resume_head(paths)
    if head and re.search(rf"\) Compiling/\w+ \({re.escape(head)}::", log) \
            and f") Merging ({head}::" not in log:
        return head
    return None


def read_steps(paths: Paths) -> dict[str, int]:
    steps: dict[str, int] = {}
    if paths.package_env.exists():
        for line in paths.package_env.read_text().splitlines():
            m = _ENTRY_RE.match(line)
            if m:
                steps[m.group("cp")] = int(m.group("step"))
    return steps


def write_step(paths: Paths, cp: str, step: int) -> None:
    paths.env_dir.mkdir(parents=True, exist_ok=True)
    env_file = paths.env_dir / f"yoi-fallback-{step}.conf"
    env_file.write_text(ENV_FILES[step])
    steps = read_steps(paths)
    steps[cp] = step
    paths.package_env.parent.mkdir(parents=True, exist_ok=True)
    body = "".join(f"{k} yoi-fallback-{v}.conf\n" for k, v in sorted(steps.items()))
    paths.package_env.write_text(
        "# Written by yoi: packages that needed a compiler-flag fallback.\n"
        "# Remove a line to retry the package with the default flags.\n" + body)


def next_step(paths: Paths, cp: str) -> int | None:
    """The step to apply after a failure of `cp`, or None if the ladder is exhausted."""
    current = read_steps(paths).get(cp, 0)
    return current + 1 if current < MAX_STEP else None
