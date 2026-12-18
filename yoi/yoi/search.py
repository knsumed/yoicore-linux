# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""`yoi search`: read-only queries through the Portage Python API.

Only read-only dbapi calls are used (cp_all, xmatch, aux_get, match).  No
dependency calculation happens here (ADR-1).
"""

from __future__ import annotations

from dataclasses import dataclass
from typing import Iterable, Protocol


@dataclass(frozen=True)
class Package:
    cp: str
    best: str | None          # best visible version in the repositories
    description: str
    installed: str | None     # installed version, if any


class Index(Protocol):
    def packages(self) -> Iterable[Package]: ...


class PortageIndex:
    """Index backed by the Portage API (imported lazily)."""

    def __init__(self):
        import portage  # noqa: F401  (raises ImportError when unavailable)

        self._portage = portage
        root = portage.settings["EROOT"]
        self._port = portage.db[root]["porttree"].dbapi
        self._vardb = portage.db[root]["vartree"].dbapi

    def packages(self) -> Iterable[Package]:
        p = self._portage
        for cp in self._port.cp_all():
            best = self._port.xmatch("bestmatch-visible", cp) or None
            desc = ""
            if best:
                try:
                    desc = self._port.aux_get(best, ["DESCRIPTION"])[0]
                except KeyError:
                    desc = ""
            inst = self._vardb.match(cp)
            installed = p.versions.cpv_getversion(inst[-1]) if inst else None
            version = p.versions.cpv_getversion(best) if best else None
            yield Package(cp, version, desc, installed)


def search(index: Index, query: str, descriptions: bool = True) -> list[Package]:
    q = query.lower()
    out = []
    for pkg in index.packages():
        if q in pkg.cp.lower() or (descriptions and q in pkg.description.lower()):
            out.append(pkg)
    # exact package-name matches first, then alphabetical
    out.sort(key=lambda p: (p.cp.split("/", 1)[-1].lower() != q, p.cp))
    return out


def format_results(results: list[Package]) -> str:
    if not results:
        return "No package found.\n"
    lines = []
    for pkg in results:
        state = f"installed {pkg.installed}" if pkg.installed else "not installed"
        avail = pkg.best or "masked"
        lines.append(f"{pkg.cp}  [{avail}]  ({state})")
        if pkg.description:
            lines.append(f"    {pkg.description}")
    lines.append(f"\n{len(results)} package(s) found.")
    return "\n".join(lines) + "\n"
