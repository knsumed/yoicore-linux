# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Which packages have no binary: read-only queries through the Portage API.

emerge decides what is installed; this module only explains its answer, from
the index that emerge has just downloaded.  No dependency calculation happens
here (ADR-1).
"""

from __future__ import annotations

from pathlib import Path
from urllib.parse import urlparse


class Binhost:
    """Recipes, installed packages and binary packages (API imported lazily)."""

    def __init__(self):
        import portage  # raises ImportError when unavailable
        import portage.exception
        import portage.util
        from portage._sets import load_default_config
        from portage.dbapi.dep_expand import dep_expand

        self._portage = portage
        self._settings = portage.config(clone=portage.settings)
        self._dep_expand = dep_expand
        db = portage.db[portage.settings["EROOT"]]
        self._port = db["porttree"].dbapi
        self._installed = db["vartree"].dbapi
        self._sets = load_default_config(portage.settings, db)
        limit, portage.util.noiselimit = portage.util.noiselimit, -1
        try:  # emerge has already shown the download errors
            db["bintree"].populate(getbinpkgs=True, getbinpkg_refresh=False, pretend=True)
        finally:
            portage.util.noiselimit = limit
        self._bin = db["bintree"].dbapi
        # False: no index at all, neither downloaded now nor kept from before.
        self.reachable = bool(db["bintree"]._remotepkgs)
        self.absent_lists = self._absent_lists(db["bintree"]._binrepos_conf.values())

    def _absent_lists(self, repos) -> list[str]:
        """Shards of the binhost without an index, while others have one."""
        cache = Path(self._settings["EROOT"], "var/cache/edb/binhost")
        absent, present = [], []
        for repo in repos:
            url = urlparse(repo.sync_uri)
            index = cache / (url.hostname or "") / url.path.lstrip("/") / "Packages"
            (present if index.exists() else absent).append(repo.name or repo.name_fallback)
        # None at all: no network, or a user who cannot write the cache.
        return absent if present else []

    def _expand(self, args: list[str]):
        """The atoms that `args` (names, atoms, sets) stand for, and the unknown names."""
        atoms, unknown = [], []
        for arg in args:
            try:
                if arg.startswith("@"):
                    atoms += self._sets.getSetAtoms(arg[1:])
                    continue
                atom = self._dep_expand(arg, mydb=self._port, settings=self._portage.settings)
            except self._portage.exception.PackageSetNotFound:
                unknown.append(arg)
                continue
            except self._portage.exception.PortageException:
                continue            # ambiguous or malformed: emerge says it better
            if self._port.cp_list(atom.cp) or self._bin.cp_list(atom.cp):
                atoms.append(atom)
            else:
                unknown.append(arg)
        return atoms, unknown

    def _available(self, atom) -> bool:
        """Is there a binary built with the options (USE) wanted here?"""
        for cpv in self._bin.match(atom):
            iuse, use = self._bin.aux_get(cpv, ["IUSE", "USE"])
            flags = {f.lstrip("+-") for f in iuse.split()}
            self._settings.setcpv(cpv, mydb=self._bin)
            if flags & set(use.split()) == flags & set(self._settings["PORTAGE_USE"].split()):
                return True
        return False

    def missing(self, args: list[str]) -> tuple[list[str], list[str]]:
        """(packages with a recipe but no binary that fits, names that do not exist)"""
        atoms, unknown = self._expand(args)
        return sorted({a.cp for a in atoms if not self._available(a)}), unknown

    def system(self) -> tuple[list[str], list[str]]:
        """(atoms of @system, packages of it neither installed nor on the binhost)"""
        atoms = self._expand(["@system"])[0]
        absent = [a for a in atoms if not self._installed.match(a) and not self._available(a)]
        return (sorted(str(a) for a in atoms if a not in absent),
                sorted(a.cp for a in absent))

    def kept_back(self) -> list[str]:
        """Installed packages whose newest recipe has no binary that fits."""
        out = []
        for cp in self._installed.cp_all():
            for cpv in self._installed.match(cp):
                best = self._port.xmatch("bestmatch-visible", f"{cp}:{cpv.slot}")
                if (best and self._portage.vercmp(best.version, cpv.version) > 0
                        and not self._available(f"={best}")):
                    out.append(f"{cpv} (recipe: {best.version})")
        return out
