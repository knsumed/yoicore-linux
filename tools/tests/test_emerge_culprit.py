# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
import emerge_culprit as ec  # noqa: E402


def test_failed_pretend_phase():
    out = " \x1b[31;01m*\x1b[39;49;00m ERROR: sys-fs/static-dev-0.1-r3::yoicore failed (pretend phase):\n"
    assert ec.culprits(out, set()) == ["sys-fs/static-dev"]


def test_only_one_side_of_a_blocker():
    out = ('[blocks B      ] app-shells/ksh ("app-shells/ksh" is soft blocking app-shells/loksh-7.8)\n')
    assert ec.culprits(out, {"app-shells/ksh", "app-shells/loksh"}) == ["app-shells/loksh"]


def test_the_member_and_not_what_it_blocks():
    out = ('[blocks B      ] sys-apps/kbd[pam] ("sys-apps/kbd[pam]" is soft blocking app-misc/vlock-2.2.3-r2)\n'
           '[blocks B      ] sci-mathematics/arb ("sci-mathematics/arb" is soft blocking sci-mathematics/flint-3.5.0)\n')
    assert ec.culprits(out, {"app-misc/vlock"}) == ["app-misc/vlock"]
    assert ec.culprits(out, {"sci-mathematics/arb"}) == ["sci-mathematics/arb"]


def test_other_failures_name_nobody():
    out = (" * ERROR: app-editors/ted-2.23-r3::yoicore failed (compile phase):\n"
           '[blocks b      ] a/x ("a/x" is soft blocking a/y-1)\n')
    assert ec.culprits(out, {"a/x", "app-editors/ted"}) == []
