# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Command-line interface of yoi (architecture §10)."""

from __future__ import annotations

import argparse
import os
import shlex
import sys
from dataclasses import dataclass, field
from pathlib import Path

from yoi import __version__, binhost, commands, cpu, fallback, policy
from yoi.errors import (EMERGE_FAILED, FALLBACK_EXHAUSTED, OK, SYNC_FAILED, USAGE,
                        NotResolved, YoiError)
from yoi.runner import INTERRUPTED, DryRunner, Runner, SubprocessRunner
from yoi import search as search_mod

DESCRIPTION = """\
yoi — package manager of yoiCore-linux.

yoi installs binary packages and compiles only with --source.  Dependency
resolution, downloads, builds and installation are done by Portage; yoi adds
defaults, a compiler-flag fallback and cleanup.
"""

EPILOG = """\
examples:
  yoi search editor           find packages whose name or description matches
  yoi install app-editors/nano
  yoi install --source nano   build nano on this machine
  yoi remove nano
  yoi update                  sync, update everything, clean up
  yoi update --pretend        show what an update would do
  yoi setup                   detect CPU and write compiler flags

exit codes:
  0 success   1 usage error   2 refused by policy   3 emerge failed
  4 build failed after every fallback step   5 sync/signature check failed
"""

NO_INDEX = "the list of binary packages could not be downloaded; check the network"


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
        print(msg, file=self.out, flush=True)   # keeps its place between emerge's lines


# --------------------------------------------------------------------------
# Verbs
# --------------------------------------------------------------------------

def merge_with_fallback(ctx: Context, argv: list[str]) -> int:
    """Run a merge; on a build failure apply the next fallback step and resume."""
    size = fallback.log_size()
    rc = ctx.runner.run(argv)
    while rc != 0:
        if rc == INTERRUPTED or rc < 0:      # rc < 0: killed by a signal
            raise YoiError("emerge was stopped", EMERGE_FAILED)
        log = fallback.log_since(size)
        if ctx.opts.pretend or fallback.MERGE_STARTED not in log:
            raise NotResolved()
        head = fallback.failed_build(ctx.paths, log)
        if head is None:
            # No build failed: a download, a file collision, ...
            raise YoiError("some packages could not be downloaded or installed; see above.\n"
                           "Run the same command again, or continue with: sudo emerge --resume",
                           EMERGE_FAILED)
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
        size = fallback.log_size()
        rc = ctx.runner.run(commands.resume(ctx.opts))
    return OK


def ensure_compiler(ctx: Context) -> None:
    vdb = ctx.paths.eroot / "var/db/pkg"
    if all(any(vdb.glob(f"{cp}-[0-9]*")) for cp in commands.TOOLCHAIN):
        return
    ctx.say("yoi: the compiler is not installed; installing it first")
    if ctx.runner.run(commands.compiler(ctx.opts)) != 0:
        raise YoiError("the compiler could not be installed", EMERGE_FAILED)


def open_binhost() -> binhost.Binhost | None:
    try:
        return binhost.Binhost()
    except ImportError:
        return None


def no_binary(packages: list[str], command: str, index: binhost.Binhost,
              what: str = "no binary package fits") -> str:
    partial = (f"But a part of the list of packages could not be downloaded "
               f"({', '.join(index.absent_lists)}):\ntry again in a few minutes first.\n"
               if index.absent_lists else "")
    return (f"{what}: {', '.join(packages)}\n{partial}"
            "yoi compiles only when you ask. To build on this machine (it can take hours):\n"
            f"  {command}")


def no_fit(what: str, command: str) -> str:
    return (f"{what}; emerge's messages above say why.\n"
            'If one is a download error (such as "HTTP Error 404"), run the same command again\n'
            'in a few minutes. If not, "no binary packages" or "use flag" means that a package\n'
            "that is needed has no binary that fits.\n"
            "To build on this machine (it can take hours):\n"
            f"  {command}")


def cmd_install(ctx: Context, atoms: list[str]) -> int:
    if not all(atoms):
        raise YoiError("a package name is empty", USAGE)
    argv = commands.install(atoms, ctx.opts)
    if ctx.opts.source:
        ensure_compiler(ctx)
        return merge_with_fallback(ctx, argv)
    try:
        return merge_with_fallback(ctx, argv)
    except NotResolved as exc:
        command = "sudo yoi install --source "
        index = open_binhost()
        if index and not index.reachable:
            raise YoiError(NO_INDEX, EMERGE_FAILED) from exc
        missing, unknown = index.missing(atoms) if index else ([], [])
        if unknown:
            raise YoiError(f"no package named {', '.join(unknown)}; try: yoi search WORD",
                           EMERGE_FAILED) from exc
        if missing:
            wanted = [a for a in atoms if a.startswith("@") or index.missing([a])[0]]
            raise YoiError(no_binary(missing, command + shlex.join(wanted), index),
                           EMERGE_FAILED) from exc
        raise YoiError(no_fit("nothing was installed", command + shlex.join(atoms)),
                       EMERGE_FAILED) from exc


def cmd_remove(ctx: Context, atoms: list[str]) -> int:
    policy.check_remove(atoms, ctx.profile)
    rc = ctx.runner.run(commands.remove(atoms, ctx.opts))
    return OK if rc == 0 else EMERGE_FAILED


def update_world(ctx: Context, argv: list[str]) -> int:
    try:
        return merge_with_fallback(ctx, argv)
    except NotResolved as exc:
        if ctx.opts.source:
            raise
        # One new package of @system without a binary stops emerge: leave it out.
        index = open_binhost()
        if index and not index.reachable:
            raise YoiError(NO_INDEX, EMERGE_FAILED) from exc
        present, absent = index.system() if index else ([], [])
        if not absent:
            raise YoiError(no_fit("the update is not complete", "sudo yoi update --source"),
                           EMERGE_FAILED) from exc
        ctx.say("yoi: " + no_binary(absent, "sudo yoi update --source", index)
                + "\nyoi: updating everything else")
        return merge_with_fallback(ctx, [*argv[:-1], "--oneshot", "@selected", *present])


def cmd_update(ctx: Context, do_sync: bool) -> int:
    for name, argv in commands.update(ctx.opts, do_sync=do_sync, kernel=os.uname().release):
        if name == "sync":
            if ctx.runner.run(argv) != 0:
                raise YoiError("repository sync or signature verification failed; "
                               "nothing was updated", SYNC_FAILED)
            continue
        if name == "world":
            if ctx.opts.source:
                ensure_compiler(ctx)
            rc = update_world(ctx, argv)
        elif name == "preserved-rebuild":
            try:
                rc = merge_with_fallback(ctx, argv)
            except NotResolved:
                if ctx.opts.source:
                    raise
                ctx.say("yoi: some packages still use old libraries and have no new binary "
                        "yet; the old libraries stay")
                continue
        else:
            rc = ctx.runner.run(argv)
            if rc == INTERRUPTED:        # the update is done; the cleanup is optional
                ctx.say("yoi: updated; nothing was removed")
                rc = OK
        if rc != OK:
            return EMERGE_FAILED
    if not ctx.opts.source and not ctx.dry_run:
        index = open_binhost()
        kept = index.kept_back() if index else []
        if kept:
            ctx.say("yoi: " + no_binary(kept, "sudo yoi update --source --no-sync", index,
                                        "no binary package fits the new version, kept"))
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
        prog="yoi-source", description=DESCRIPTION, epilog=EPILOG,
        formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("-V", "--version", action="version", version=f"yoi-source {__version__}")
    sub = ap.add_subparsers(dest="command", metavar="COMMAND")

    p = sub.add_parser("install", parents=[common], help="install packages",
                       description="Install binary packages.")
    p.add_argument("atoms", nargs="+", metavar="PACKAGE")
    p.add_argument("-s", "--source", action="store_true",
                   help="build the named packages on this machine, and what they "
                        "need that has no binary")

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
                   help="also build, on this machine, what has no binary package")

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
    if (runner is None and not (args.dry_run or args.pretend) and args.command != "search"
            and os.geteuid() != 0):
        print(f"yoi: {args.command} changes the system; run it as root: sudo yoi ...",
              file=sys.stderr)
        return USAGE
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
    except KeyboardInterrupt:
        return INTERRUPTED
    ap.error(f"unknown command {args.command}")  # pragma: no cover
    return USAGE  # pragma: no cover
