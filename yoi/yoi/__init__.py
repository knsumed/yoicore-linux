# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""yoi — the package manager front-end of yoiCore-linux.

yoi never resolves dependencies itself: every change to the system is made
by Portage (`emerge`, `emaint`).  See docs/architecture.md, ADR-1 and §10.
"""

__version__ = "0.1.0"
