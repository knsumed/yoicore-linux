# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""yoi-installer — guided installer of yoiCore-linux (architecture §12).

Structure:
  plan.py      InstallPlan: every choice, validated, no side effects
  answers.py   TOML answers file -> InstallPlan (automated installs, tests)
  disks.py     block device discovery and partition naming
  steps.py     InstallPlan -> ordered list of commands (pure)
  executor.py  runs the steps (or prints them with --dry-run), logs, cleans up
  hub.py       interactive menu (state machine) -> InstallPlan
  screen.py    curses front-end of the hub (gray theme)
  cli.py       entry point
"""

__version__ = "0.1.0"
