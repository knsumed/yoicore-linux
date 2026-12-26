# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Translate yoi verbs into Portage command lines.

These are pure functions: they return argv lists and never run anything, so
the mapping can be checked exhaustively by unit tests (test plan U-YOI-1/2).
yoi adds no dependency logic here; the resolver is always emerge's.
"""

from __future__ import annotations

from dataclasses import dataclass

from yoi.policy import atom_cp

EMERGE = "emerge"
EMAINT = "emaint"
# What only building needs is not kept: `yoi update` does not update it either.
DEPCLEAN = (EMERGE, "--depclean", "--with-bdeps=n")
TOOLCHAIN = ("llvm-core/clang", "llvm-core/lld")
# Their source has no public address: only `yoi update` brings new ones.
OURS = ("app-admin/yoi", "app-admin/yoi-installer", "app-admin/yoi-source", "app-misc/yoicore-branding")


@dataclass(frozen=True)
class Options:
    """Global options shared by every verb."""

    yes: bool = False        # do not pass --ask
    pretend: bool = False    # pass --pretend (nothing is changed)
    source: bool = False     # allow building from source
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
    # Binary only (architecture C70): a package without a binary is an error,
    # never a long build.  With --source, binaries still come first.
    # Not --usepkgonly=n: Portage 3.0.83 then ignores the ebuilds all the same.
    # No binpkg of what is compiled here: unsigned, Portage refuses to install it.
    only = ["--buildpkg=n"] if opts.source else ["--usepkgonly"]
    return ["--getbinpkg", *only, "--binpkg-respect-use=y"]


def _not_ours(opts: Options) -> list[str]:
    return [f"--exclude={cp}" for cp in OURS] if opts.source else []


def install(atoms: list[str], opts: Options) -> list[str]:
    if not atoms:
        raise ValueError("install needs at least one package")
    argv = [EMERGE, *_common(opts), *_binpkg(opts)]
    if opts.source:  # compile the packages named, not everything they need
        cps = [atom_cp(a) for a in atoms if not a.startswith("@")]
        argv += [f"--usepkg-exclude={cp if '/' in cp else '*/' + cp}" for cp in cps]
    return [*argv, *atoms]


def compiler(opts: Options) -> list[str]:
    """The default compiler, which `yoi update` cleans up: nothing needs it."""
    return [EMERGE, "--oneshot", "--noreplace", *_common(opts),
            *_binpkg(Options()), *TOOLCHAIN]


def remove(atoms: list[str], opts: Options) -> list[str]:
    if not atoms:
        raise ValueError("remove needs at least one package")
    # --depclean with atoms only removes packages that nothing else needs:
    # safer than --unmerge, which yoi does not offer in the MVP.
    return [*DEPCLEAN, *_common(opts), *atoms]


def sync() -> list[str]:
    # Signature verification is configured in repos.conf
    # (sync-git-verify-commit-signature); a failed check makes emaint fail.
    return [EMAINT, "sync", "--auto"]


def update_world(opts: Options) -> list[str]:
    # No --with-bdeps: it would install the build tools of every binary package.
    # --rebuilt-binaries: a package is often published again under the same
    # version.  Timestamp 0 takes only builds newer than the installed one:
    # Portage's default would undo what the user compiled, even downgrade it.
    # --keep-going: one failed download must not stop the others; a failed
    # build must, for the fallback ladder.
    keep_going = [] if opts.source else ["--keep-going"]
    return [EMERGE, "--update", "--deep", "--newuse",
            "--rebuilt-binaries", "--rebuilt-binaries-timestamp=0", *keep_going,
            *_common(opts), *_binpkg(opts), *_not_ours(opts), "@world"]


def preserved_rebuild(opts: Options) -> list[str]:
    return [EMERGE, *_common(opts), *_binpkg(opts), *_not_ours(opts), "@preserved-rebuild"]


def depclean(opts: Options, kernel: str = "") -> list[str]:
    """`kernel` is the running one (uname -r): the way back if the new one fails."""
    keep = [f"--exclude=sys-kernel/vanilla-kernel:{kernel.split('-')[0]}"] if kernel else []
    return [*DEPCLEAN, *keep, *_common(opts)]


def update(opts: Options, do_sync: bool = True, kernel: str = "") -> list[tuple[str, list[str]]]:
    """Ordered steps of `yoi update`: (step name, argv)."""
    steps: list[tuple[str, list[str]]] = []
    # Syncing changes the repository: never done in --pretend mode.
    if do_sync and not opts.pretend:
        steps.append(("sync", sync()))
    steps.append(("world", update_world(opts)))
    steps.append(("preserved-rebuild", preserved_rebuild(opts)))
    steps.append(("depclean", depclean(opts, kernel)))
    return steps


def resume(opts: Options) -> list[str]:
    """Continue an interrupted merge after a fallback step was applied."""
    return [EMERGE, "--resume", *_common(opts)]


def search_fallback(query: str) -> list[str]:
    """Used only when the Portage Python API is not importable."""
    return [EMERGE, "--search", query]
