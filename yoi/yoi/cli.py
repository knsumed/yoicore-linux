# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Command-line interface of yoi (architecture §10)."""

from __future__ import annotations

import argparse
import os
import sys
from dataclasses import dataclass, field
from pathlib import Path

from yoi import __version__, commands, cpu, fallback, policy
from yoi.errors import (EMERGE_FAILED, FALLBACK_EXHAUSTED, OK, SYNC_FAILED, USAGE,
                        YoiError)
from yoi.runner import DryRunner, Runner, SubprocessRunner
from yoi import search as search_mod

DESCRIPTION = """\
yoi — package manager of yoiCore-linux.

yoi installs binary packages when they match your USE flags and builds from
source otherwise.  Dependency resolution, downloads, builds and installation
are done by Portage; yoi adds defaults, a compiler-flag fallback and cleanup.
"""

EPILOG = """\
examples:
  yoi search editor           find packages whose name or description matches
  yoi install app-editors/nano
  yoi install --source nano   build from source even if a binary exists
  yoi remove nano
  yoi update                  sync, update everything, clean up
  yoi update --pretend        show what an update would do
  yoi setup                   detect CPU and write compiler flags

exit codes:
  0 success   1 usage error   2 refused by policy   3 emerge failed
  4 build failed after every fallback step   5 sync/signature check failed
"""


@dataclass
class Context:
    runner: Runner
    opts: commands.Options
    paths: fallback.Paths = field(default_factory=fallback.Paths)
    dry_run: bool = False
    out: object = sys.stdout

    @property
    def profile(self) -> Path:
        return self.paths.eroot / "etc/portage/make.profile"

    def say(self, msg: str) -> None:
        print(msg, file=self.out)


# --------------------------------------------------------------------------
# Verbs
# --------------------------------------------------------------------------

def merge_with_fallback(ctx: Context, argv: list[str]) -> int:
    """Run a merge; on a build failure apply the next fallback step and resume."""
    before = fallback.resume_signature(ctx.paths)
    rc = ctx.runner.run(argv)
    while rc != 0:
        if ctx.dry_run or ctx.opts.pretend:
            return EMERGE_FAILED
        after = fallback.resume_signature(ctx.paths)
        head = fallback.resume_head(ctx.paths)
        if head is None or after == before:
            # Nothing was being built (resolution error, answer "No", ...):
            # never guess, just report emerge's failure.
            return EMERGE_FAILED
        cp = fallback.cpv_to_cp(head)
        step = fallback.next_step(ctx.paths, cp)
        if step is None:
            raise YoiError(
                f"{head} failed to build with every fallback step; "
                f"see its build log. Entry kept in {ctx.paths.package_env}",
                FALLBACK_EXHAUSTED)
        ctx.say(f"yoi: {head} failed to build; retrying with fallback step {step} "
                f"({'generic x86-64 flags' if step == 1 else 'generic flags + GCC'})")
        fallback.write_step(ctx.paths, cp, step)
        before = after
        rc = ctx.runner.run(commands.resume(ctx.opts))
    return OK


def cmd_install(ctx: Context, atoms: list[str]) -> int:
    return merge_with_fallback(ctx, commands.install(atoms, ctx.opts))


def cmd_remove(ctx: Context, atoms: list[str]) -> int:
    policy.check_remove(atoms, ctx.profile)
    rc = ctx.runner.run(commands.remove(atoms, ctx.opts))
    return OK if rc == 0 else EMERGE_FAILED


def cmd_update(ctx: Context, do_sync: bool) -> int:
    for name, argv in commands.update(ctx.opts, do_sync=do_sync):
        if name == "sync":
            if ctx.runner.run(argv) != 0:
                raise YoiError("repository sync or signature verification failed; "
                               "nothing was updated", SYNC_FAILED)
        elif name in ("world", "preserved-rebuild"):
            rc = merge_with_fallback(ctx, argv)
            if rc != OK:
                return rc
        else:
            if ctx.runner.run(argv) != 0:
                return EMERGE_FAILED
    return OK


def cmd_search(ctx: Context, query: str, names_only: bool, index=None) -> int:
    if index is None:
        try:
            index = search_mod.PortageIndex()
        except ImportError:
            rc = ctx.runner.run(commands.search_fallback(query))
            return OK if rc == 0 else EMERGE_FAILED
    results = search_mod.search(index, query, descriptions=not names_only)
    ctx.out.write(search_mod.format_results(results))
    return OK


def cmd_setup(ctx: Context, level: str | None = None, flags: list[str] | None = None) -> int:
    level = level or cpu.detect_psabi_level()
    flags = cpu.detect_cpu_flags() if flags is None else flags
    content = cpu.render_make_conf(level, flags)
    make_conf = ctx.paths.eroot / "etc/portage/make.conf"
    target = make_conf / "50-yoi-cpu.conf"
    ctx.say(f"detected psABI level: {level}")
    ctx.say(f"CPU_FLAGS_X86: {' '.join(flags) if flags else '(cpuid2cpuflags not available)'}")
    if ctx.dry_run or ctx.opts.pretend:
        ctx.say(f"would write {target}:\n{content}")
        return OK
    if make_conf.exists() and not make_conf.is_dir():
        raise YoiError(f"{make_conf} is a file; yoiCore expects a directory "
                       "(see docs/architecture.md §5.2)", USAGE)
    make_conf.mkdir(parents=True, exist_ok=True)
    target.write_text(content)
    ctx.say(f"wrote {target}")
    return OK


# --------------------------------------------------------------------------
# Argument parsing
# --------------------------------------------------------------------------

def build_parser() -> argparse.ArgumentParser:
    common = argparse.ArgumentParser(add_help=False)
    g = common.add_argument_group("common options")
    g.add_argument("-y", "--yes", action="store_true", help="do not ask for confirmation")
    g.add_argument("-p", "--pretend", action="store_true",
                   help="show what would be done; change nothing")
    g.add_argument("--dry-run", action="store_true",
                   help="print the Portage commands instead of running them")
    g.add_argument("-q", "--quiet", action="store_true", help="less verbose Portage output")

    ap = argparse.ArgumentParser(
        prog="yoi", description=DESCRIPTION, epilog=EPILOG,
        formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("-V", "--version", action="version", version=f"yoi {__version__}")
    sub = ap.add_subparsers(dest="command", metavar="COMMAND")

    p = sub.add_parser("install", parents=[common], help="install packages",
                       description="Install packages (binary if available, else from source).")
    p.add_argument("atoms", nargs="+", metavar="PACKAGE")
    p.add_argument("-s", "--source", action="store_true",
                   help="build from source; never use binary packages")

    p = sub.add_parser("remove", parents=[common], help="remove packages",
                       description="Remove packages that nothing else depends on. "
                                   "Packages of the base system (@system) are refused.")
    p.add_argument("atoms", nargs="+", metavar="PACKAGE")

    p = sub.add_parser("update", parents=[common], help="update the whole system",
                       description="Sync the repositories (signature checked), update "
                                   "@world, rebuild packages using old libraries, and "
                                   "remove packages that are no longer needed.")
    p.add_argument("--no-sync", action="store_true", help="do not sync the repositories first")
    p.add_argument("-s", "--source", action="store_true",
                   help="build from source; never use binary packages")

    p = sub.add_parser("search", parents=[common], help="search packages",
                       description="Search package names and descriptions.")
    p.add_argument("query")
    p.add_argument("-n", "--names-only", action="store_true",
                   help="match package names only, not descriptions")

    sub.add_parser("setup", parents=[common], help="detect the CPU and write compiler flags",
                   description="Detect the x86-64 psABI level and CPU_FLAGS_X86, and write "
                               "them to /etc/portage/make.conf/50-yoi-cpu.conf.")
    return ap


def main(argv: list[str] | None = None, runner: Runner | None = None,
         paths: fallback.Paths | None = None, out=None) -> int:
    ap = build_parser()
    try:
        args = ap.parse_args(argv)
    except SystemExit as exc:          # argparse: --help (0) or usage error (2)
        return OK if exc.code == 0 else USAGE
    if not args.command:
        ap.print_help()
        return USAGE

    opts = commands.Options(yes=args.yes, pretend=args.pretend,
                            source=getattr(args, "source", False),
                            verbose=not args.quiet)
    if runner is None:
        runner = DryRunner(out) if args.dry_run else SubprocessRunner()
    eroot = Path(os.environ.get("EROOT", os.environ.get("ROOT", "/")))
    ctx = Context(runner=runner, opts=opts, paths=paths or fallback.Paths(eroot),
                  dry_run=args.dry_run, out=out or sys.stdout)
    try:
        if args.command == "install":
            return cmd_install(ctx, args.atoms)
        if args.command == "remove":
            return cmd_remove(ctx, args.atoms)
        if args.command == "update":
            return cmd_update(ctx, do_sync=not args.no_sync)
        if args.command == "search":
            return cmd_search(ctx, args.query, args.names_only)
        if args.command == "setup":
            return cmd_setup(ctx)
    except YoiError as exc:
        print(f"yoi: {exc}", file=sys.stderr)
        return exc.code
    ap.error(f"unknown command {args.command}")  # pragma: no cover
    return USAGE  # pragma: no cover
