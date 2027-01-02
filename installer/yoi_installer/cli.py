# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Entry point: `yoi-installer` (interactive) or `yoi-installer --answers FILE`."""

from __future__ import annotations

import argparse
import os
import subprocess
import sys
import termios
import time
from pathlib import Path

from yoi_installer import __version__, answers, disks, hub
from yoi_installer.executor import Executor, InstallError
from yoi_installer.plan import PlanError
from yoi_installer.steps import RELEASE, REMOVE_ADDED, build_steps, run as run_step

LOG = Path("/var/log/yoi-installer.log")


def build_parser() -> argparse.ArgumentParser:
    ap = argparse.ArgumentParser(
        prog="yoi-installer",
        description="Install yoiCore-linux on a disk (GPT, ext4 or btrfs, GRUB, "
                    "one administrator user with sudo).",
        epilog="Without --answers, an interactive menu lets you configure each entry; "
               "nothing is written to disk before you choose Install and type YES.")
    ap.add_argument("--answers", type=Path, metavar="FILE",
                    help="TOML answers file for an unattended installation")
    ap.add_argument("--yes", action="store_true",
                    help="with --answers: do not ask for the final confirmation")
    ap.add_argument("--dry-run", action="store_true",
                    help="print every step instead of running it")
    ap.add_argument("--log", type=Path, default=LOG, help=f"log file (default {LOG})")
    ap.add_argument("--rootfs", type=Path, help="system image to install (squashfs)")
    ap.add_argument("-V", "--version", action="version", version=f"yoi-installer {__version__}")
    return ap


def confirm_on_terminal(summary: str, stdin=None, out=None) -> bool:
    stdin, out = stdin or sys.stdin, out or sys.stdout
    print(summary, file=out)
    print("\nType YES to change the disk as written above and install: ", end="", file=out, flush=True)
    return stdin.readline().strip() == "YES"


def restart(out, seconds: int = 15) -> None:
    """Into the new system.  The live system runs from the medium: it stays in until the end."""
    print("\nInstallation complete.\n"
          "Remove the installation medium when the screen goes black.\n", file=out)
    try:
        for left in range(seconds, 0, -1):
            print(f"\rRestarting in {left} s (Ctrl-C: stay here) ", end="", file=out, flush=True)
            time.sleep(1)
    except KeyboardInterrupt:
        print("\nType reboot when you are ready.", file=out)
        return
    print(file=out)
    subprocess.run(["reboot"], check=False)


def main(argv: list[str] | None = None, runner=None, executor: Executor | None = None,
         stdin=None, out=None) -> int:
    args = build_parser().parse_args(argv)
    out = out or sys.stdout
    h = None
    try:
        if args.answers:
            plan = answers.load(args.answers)
            if args.rootfs:
                plan.rootfs = args.rootfs
            if not args.dry_run and not args.yes and \
                    not confirm_on_terminal(plan.summary(), stdin, out):
                print("Cancelled; nothing was changed.", file=out)
                return 1
        else:
            if runner is None:
                from yoi_installer.screen import run_curses
                runner = run_curses
            h = hub.Hub(disks.list_disks(), firmware=disks.firmware_mode(), rootfs=args.rootfs,
                        network_status=disks.network_status, free_space=disks.free_space, partitions=disks.read_manual)
            plan = hub.run(h, runner)
    except PlanError as exc:
        print(f"yoi-installer: {exc}", file=sys.stderr)
        return 2
    except (KeyboardInterrupt, hub.Cancelled):
        print("Cancelled; only the partitions written with cfdisk were changed." if h and h.partitioned
              else "Cancelled; nothing was changed.", file=out)
        return 1

    if not args.dry_run and os.geteuid() != 0 and executor is None:
        print("yoi-installer: must run as root", file=sys.stderr)
        return 2

    executor = executor or Executor(log_path=None if args.dry_run else args.log,
                                    dry_run=args.dry_run, out=out)
    while True:
        plan.nvidia = disks.nvidia_card()
        steps = build_steps(plan)
        cleanup = [run_step("Release the disk after failure", "sh", "-c", RELEASE, "sh", plan.disk,
                            plan.target)]
        if plan.free:       # room for another try, and a disk as it was
            cleanup.append(run_step("Remove the new partitions after failure", "sh", "-c", REMOVE_ADDED,
                                    "sh", plan.disk, *plan.part_uuids))
        try:
            executor.execute(steps, cleanup=cleanup)
            break
        except InstallError as exc:
            print(f"\nyoi-installer: installation failed: {exc}\n", file=sys.stderr)
            if args.answers:
                print(f"See {args.log}", file=sys.stderr)
                return 3
            print("\n".join(executor.tail(12)), f"\n\nAll messages: {args.log}", file=out)
            print("Enter: back to the menu, your choices are kept.  Ctrl-C: leave. ", end="",
                  file=out, flush=True)
            try:
                if stdin is None and sys.stdin.isatty():    # an Enter from before would hide all this
                    termios.tcflush(sys.stdin, termios.TCIFLUSH)
                (stdin or sys.stdin).readline()
                h.done, h.failed = False, True
                plan = hub.run(h, runner)
            except (KeyboardInterrupt, hub.Cancelled):
                print(file=out)
                return 3
    if not args.dry_run:
        if args.answers:
            print("Installation complete. Remove the installation medium and reboot.", file=out)
        else:
            restart(out)
    return 0


if __name__ == "__main__":  # pragma: no cover
    sys.exit(main())
