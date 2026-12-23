# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Translate yoi verbs into Portage command lines.

These are pure functions: they return argv lists and never run anything, so
the mapping can be checked exhaustively by unit tests (test plan U-YOI-1/2).
yoi adds no dependency logic here; the resolver is always emerge's.
"""

from __future__ import annotations

from dataclasses import dataclass

EMERGE = "emerge"
EMAINT = "emaint"


@dataclass(frozen=True)
class Options:
    """Global options shared by every verb."""

    yes: bool = False        # do not pass --ask
    pretend: bool = False    # pass --pretend (nothing is changed)
    source: bool = False     # build from source: never use binary packages
    verbose: bool = True


def _common(opts: Options) -> list[str]:
    args: list[str] = []
    if opts.verbose:
        args.append("--verbose")
    if opts.pretend:
        args.append("--pretend")
    elif not opts.yes:
        args.append("--ask")
    return args


def _binpkg(opts: Options) -> list[str]:
    # Default policy (architecture §8): binary first; Portage itself falls
    # back to a source build when the binpkg's USE flags differ.
    if opts.source:
        return ["--usepkg=n", "--getbinpkg=n"]
    return ["--getbinpkg", "--binpkg-respect-use=y"]


def install(atoms: list[str], opts: Options) -> list[str]:
    if not atoms:
        raise ValueError("install needs at least one package")
    return [EMERGE, *_common(opts), *_binpkg(opts), *atoms]


def remove(atoms: list[str], opts: Options) -> list[str]:
    if not atoms:
        raise ValueError("remove needs at least one package")
    # --depclean with atoms only removes packages that nothing else needs:
    # safer than --unmerge, which yoi does not offer in the MVP.
    return [EMERGE, "--depclean", *_common(opts), *atoms]


def sync() -> list[str]:
    # Signature verification is configured in repos.conf
    # (sync-git-verify-commit-signature); a failed check makes emaint fail.
    return [EMAINT, "sync", "--auto"]


def update_world(opts: Options) -> list[str]:
    return [EMERGE, "--update", "--deep", "--newuse", "--with-bdeps=y",
            *_common(opts), *_binpkg(opts), "@world"]


def preserved_rebuild(opts: Options) -> list[str]:
    return [EMERGE, *_common(opts), *_binpkg(opts), "@preserved-rebuild"]


def depclean(opts: Options) -> list[str]:
    return [EMERGE, "--depclean", *_common(opts)]


def update(opts: Options, do_sync: bool = True) -> list[tuple[str, list[str]]]:
    """Ordered steps of `yoi update`: (step name, argv)."""
    steps: list[tuple[str, list[str]]] = []
    # Syncing changes the repository: never done in --pretend mode.
    if do_sync and not opts.pretend:
        steps.append(("sync", sync()))
    steps.append(("world", update_world(opts)))
    steps.append(("preserved-rebuild", preserved_rebuild(opts)))
    steps.append(("depclean", depclean(opts)))
    return steps


def resume(opts: Options) -> list[str]:
    """Continue an interrupted merge after a fallback step was applied."""
    return [EMERGE, "--resume", *_common(opts)]


def search_fallback(query: str) -> list[str]:
    """Used only when the Portage Python API is not importable."""
    return [EMERGE, "--search", query]
