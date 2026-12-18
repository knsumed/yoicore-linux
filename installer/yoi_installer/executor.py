# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Run (or print) the installation steps, with logging and cleanup on failure."""

from __future__ import annotations

import os
import shlex
import subprocess
import sys
from pathlib import Path
from typing import Callable

from yoi_installer.steps import Step, render_fstab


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
                 uuid_of: Callable[[str], str] | None = None,
                 progress: Callable[[int, int, str], None] | None = None):
        self.dry_run = dry_run
        self.out = out or sys.stdout
        self.log_path = log_path
        self._run = runner or self._subprocess
        self.uuid_of = uuid_of or (lambda d: f"<UUID of {d}>" if dry_run else blkid_uuid(d))
        self.progress = progress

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
            return cmd
        if step.kind == "write":
            if step.append:
                return f"append to {step.path}"
            return f"write {step.path} (mode {step.mode:o})"
        return f"write {step.path} (UUIDs from blkid)"

    # -- execution ----------------------------------------------------------------------
    def _subprocess(self, step: Step) -> int:
        proc = subprocess.run(list(step.argv), input=step.stdin, text=True, cwd=step.cwd,
                              capture_output=True)
        for stream in (proc.stdout, proc.stderr):
            if stream and stream.strip():
                self.log(stream.rstrip())
        return proc.returncode

    def _apply(self, step: Step) -> None:
        if step.kind == "run":
            rc = self._run(step)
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
            if self.progress:
                self.progress(i, total, step.title)
            if self.dry_run:
                print(line, file=self.out)
                if step.kind == "fstab":
                    print(render_fstab(step.fstab, self.uuid_of), end="", file=self.out)
                continue
            try:
                self._apply(step)
            except Exception as exc:
                self.log(f"ERROR: {exc}")
                for c in cleanup or []:
                    try:
                        self._apply(c)
                    except Exception as cexc:  # keep going: best-effort cleanup
                        self.log(f"cleanup: {cexc}")
                raise InstallError(str(exc)) from exc
        self.log("installation finished")
