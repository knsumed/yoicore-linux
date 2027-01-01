# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Run (or print) the installation steps, with logging and cleanup on failure."""

from __future__ import annotations

import contextlib
import os
import re
import shlex
import shutil
import signal
import socket
import subprocess
import sys
import time
from pathlib import Path
from typing import Callable

from yoi_installer.steps import Step, render_fstab


_ANSI = re.compile(r"\x1b\[[0-9;?]*[A-Za-z]")


class InstallError(RuntimeError):
    pass


def blkid_uuid(device: str) -> str:
    out = subprocess.run(["blkid", "--match-tag", "UUID", "--output", "value", device],
                         check=True, capture_output=True, text=True).stdout.strip()
    if not out:
        raise InstallError(f"no UUID found for {device}")
    return out


class Executor:
    def __init__(self, log_path: Path | None = None, dry_run: bool = False,
                 out=None, runner: Callable | None = None,
                 uuid_of: Callable[[str], str] | None = None):
        self.dry_run = dry_run
        self.out = out or sys.stdout
        self.log_path = log_path
        self._run = runner or self._subprocess
        self.uuid_of = uuid_of or (lambda d: f"<UUID of {d}>" if dry_run else blkid_uuid(d))
        self.current = ""

    # -- logging ------------------------------------------------------------------
    def log(self, msg: str) -> None:
        if self.log_path:
            with open(self.log_path, "a") as fh:
                fh.write(msg + "\n")

    @staticmethod
    def describe(step: Step) -> str:
        if step.kind == "run":
            cmd = shlex.join(step.argv)
            if step.cwd:
                cmd = f"(cd {shlex.quote(step.cwd)} && {cmd})"
            if step.stdin is not None:
                cmd += " <<< [hidden]" if step.secret else " <<< " + repr(step.stdin)
            if step.beside:
                cmd += "  with: " + shlex.join(step.beside)
            return cmd
        if step.kind == "write":
            if step.append:
                return f"append to {step.path}"
            return f"write {step.path} (mode {step.mode:o})"
        return f"write {step.path} (UUIDs from blkid)"

    # -- execution ----------------------------------------------------------------------
    def _subprocess(self, step: Step) -> int:
        """The output goes to the log; its last line and the time are shown meanwhile."""
        with open(self.log_path or os.devnull, "ab") as log:
            start, position = time.monotonic(), log.tell()
            proc = subprocess.Popen(step.argv, cwd=step.cwd, stdout=log, stderr=subprocess.STDOUT,
                                    stdin=subprocess.DEVNULL if step.stdin is None else subprocess.PIPE)
            procs = [proc]
            try:
                if step.beside:
                    procs.append(subprocess.Popen(step.beside, stdout=log, stderr=subprocess.STDOUT,
                                                  stdin=subprocess.DEVNULL))
                if step.stdin is not None:
                    try:
                        proc.stdin.write(step.stdin.encode())
                        proc.stdin.close()
                    except BrokenPipeError:     # it failed already: its exit code tells
                        pass
                while True:
                    try:
                        return proc.wait(timeout=1)
                    except subprocess.TimeoutExpired:
                        self._show(int(time.monotonic() - start), self.tail(1, position))
            finally:    # also the command beside it: nothing may still write on the disk
                for p in procs:
                    p.kill()
                for p in procs:
                    with contextlib.suppress(subprocess.TimeoutExpired):    # a dead disk
                        p.wait(timeout=10)

    def tail(self, lines: int, position: int = 0) -> list[str]:
        """The last lines written in the log after a position."""
        if not self.log_path:
            return []
        with open(self.log_path, "rb") as fh:
            fh.seek(max(position, fh.seek(0, os.SEEK_END) - 8192))
            text = _ANSI.sub("", fh.read().decode(errors="replace"))
        return [line for line in re.split(r"[\r\n]+", text) if line.strip()][-lines:]

    def _show(self, seconds: int, last: list[str]) -> None:
        if not self.out.isatty():
            return
        width = shutil.get_terminal_size().columns - 1
        text = f"{self.current}  {seconds // 60}:{seconds % 60:02d}  {''.join(last).strip()}"
        print(f"\r\033[K{text[:width]}", end="", file=self.out, flush=True)

    def _wait_for_network(self, limit: int) -> None:
        """A name tells: the default route stays while the router restarts."""
        start = time.monotonic()
        while (waited := int(time.monotonic() - start)) < limit:
            self._show(waited, ["waiting for the network"])
            try:
                socket.getaddrinfo("github.com", 443)
                return
            except OSError:
                time.sleep(5)

    def _apply(self, step: Step) -> None:
        if step.kind == "run":
            for left in reversed(range(step.tries)):
                rc = self._run(step)
                if rc == 0 or not left:
                    break
                self.log(f"failed (exit {rc}), trying again")
                time.sleep(5)
                self._wait_for_network(step.network_wait)
            if rc != 0:
                raise InstallError(f"{step.title} failed (exit {rc}): {self.describe(step)}")
        elif step.kind == "write":
            path = Path(step.path)
            path.parent.mkdir(parents=True, exist_ok=True)
            if step.append:
                with path.open("a") as fh:
                    fh.write(step.content)
            else:
                path.write_text(step.content)
                os.chmod(path, step.mode)
        elif step.kind == "fstab":
            path = Path(step.path)
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(render_fstab(step.fstab, self.uuid_of))
        else:  # pragma: no cover
            raise InstallError(f"unknown step kind {step.kind}")

    def execute(self, steps: list[Step], cleanup: list[Step] | None = None) -> None:
        total = len(steps)
        for i, step in enumerate(steps, 1):
            line = f"[{i}/{total}] {step.title}: {self.describe(step)}"
            self.log(line)
            if self.dry_run:
                print(line, file=self.out)
                if step.kind == "fstab":
                    print(render_fstab(step.fstab, self.uuid_of), end="", file=self.out)
                continue
            self.current = f"[{i}/{total}] {step.title}"
            print(self.current, end="", file=self.out, flush=True)
            try:
                self._apply(step)
                print(("\r\033[K" + self.current) if self.out.isatty() else "", file=self.out)
            except (Exception, KeyboardInterrupt) as exc:
                print(file=self.out)
                self.log(f"ERROR: {exc}")
                print("Cleaning up, please wait", file=self.out, flush=True)
                # A second Ctrl-C would leave the disk mounted.
                old = signal.signal(signal.SIGINT, signal.SIG_IGN)
                for c in cleanup or []:
                    try:
                        self._apply(c)
                    except Exception as cexc:  # keep going: best-effort cleanup
                        self.log(f"cleanup: {cexc}")
                signal.signal(signal.SIGINT, old)
                raise InstallError(str(exc) or "stopped with Ctrl-C") from exc
        self.log("installation finished")
