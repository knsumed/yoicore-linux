# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Policy checks applied before Portage is called (test plan U-YOI-3)."""

from __future__ import annotations

import re
from pathlib import Path

from yoi.errors import POLICY, YoiError

_ATOM_CP_RE = re.compile(
    r"^[<>=~!]*(?P<cp>(?:[\w+.-]+/)?[\w+-]+?)(?:-\d+(?:\.\d+)*[a-z]?(?:_[a-z]+\d*)*(?:-r\d+)?)?\*?"
    r"(?::[^\[]*)?(?:\[.*\])?$"
)


def atom_cp(atom: str) -> str:
    """Return the [category/]package part of a user-supplied atom."""
    m = _ATOM_CP_RE.match(atom.split("::", 1)[0])
    if not m:
        raise YoiError(f"not a valid package atom: {atom}", 1)
    return m.group("cp")


def _profile_files(profile: Path, name: str, seen: set[Path] | None = None) -> list[Path]:
    """Files called `name` in a profile and its parents, parents first."""
    seen = seen if seen is not None else set()
    profile = profile.resolve()
    if profile in seen:
        return []
    seen.add(profile)
    out: list[Path] = []
    parent_file = profile / "parent"
    if parent_file.exists():
        for line in parent_file.read_text().splitlines():
            line = line.strip()
            if line and not line.startswith("#"):
                out += _profile_files(profile / line, name, seen)
    if (profile / name).exists():
        out.append(profile / name)
    return out


def system_set(profile: Path) -> set[str]:
    """Category/package names in @system according to the profile `packages` files."""
    members: set[str] = set()
    for f in _profile_files(profile, "packages"):
        for line in f.read_text().splitlines():
            line = line.strip()
            if line.startswith("-*"):
                members.discard(atom_cp(line[2:]))
            elif line.startswith("*"):
                members.add(atom_cp(line[1:]))
    return members


def check_remove(atoms: list[str], profile: Path) -> None:
    """Refuse to remove sets and members of @system (exit code 2)."""
    sets = [a for a in atoms if a.startswith("@")]
    if sets:
        raise YoiError(
            f"yoi does not remove a whole set ({', '.join(sets)}): name its packages, or run\n"
            f"  sudo emerge --ask --deselect {' '.join(sets)}\n"
            "  sudo emerge --ask --depclean", POLICY)
    system = system_set(profile)
    names = {cp.split("/", 1)[1]: cp for cp in system}
    refused = []
    for atom in atoms:
        cp = atom_cp(atom)
        if cp in system or ("/" not in cp and cp in names):
            refused.append(atom)
    if refused:
        raise YoiError(
            "refusing to remove part of the base system (@system): "
            + ", ".join(refused), POLICY)
