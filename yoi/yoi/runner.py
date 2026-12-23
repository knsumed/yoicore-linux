# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Run Portage commands.

The real runner inherits the terminal (stdin/stdout/stderr) so that
`emerge --ask` prompts and colours behave exactly as with plain emerge.
Tests replace it with a recording fake.
"""

from __future__ import annotations

import shlex
import subprocess
import sys
from typing import Protocol


INTERRUPTED = 130      # Ctrl-C; emerge also returns it when the answer is No


class Runner(Protocol):
    def run(self, argv: list[str]) -> int: ...


class SubprocessRunner:
    def run(self, argv: list[str]) -> int:
        try:
            return subprocess.call(argv)
        except FileNotFoundError:
            print(f"yoi: command not found: {argv[0]} (is Portage installed?)", file=sys.stderr)
            return 127
        except KeyboardInterrupt:
            return INTERRUPTED


class DryRunner:
    """--dry-run: print the commands yoi would run, run nothing."""

    def __init__(self, out=None):
        self.out = out or sys.stdout

    def run(self, argv: list[str]) -> int:
        print("would run: " + shlex.join(argv), file=self.out)
        return 0
