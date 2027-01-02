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


def test_a_member_of_a_dependency_cycle():
    out = (" * Error: circular dependencies:\n"
           "(virtual/qmail-1.03-r1:0/0::yoicore, ebuild scheduled for merge) depends on\n"
           " (mail-mta/netqmail-1.06-r14:0/0::yoicore, ebuild scheduled for merge) (runtime)\n"
           "   (net-mail/vpopmail-5.4.33-r9:0/0::yoicore, ebuild scheduled for merge) (runtime)\n")
    assert ec.culprits(out, {"mail-mta/netqmail", "net-mail/other"}) == ["mail-mta/netqmail"]


def test_a_member_that_needs_an_excluded_package():
    out = ("- mail-mta/netqmail-1.06-r14::yoicore (masked by: exclude option)\n\n"
           '(dependency required by "virtual/qmail-1.03-r1::yoicore" [ebuild])\n'
           '(dependency required by "net-mail/qmhandle-1.3.2-r1::yoicore" [ebuild])\n'
           '(dependency required by "@ci-list" [argument])\n')
    assert ec.culprits(out, {"net-mail/qmhandle", "a/b"}) == ["net-mail/qmhandle"]


def test_the_member_that_asked_for_one_side_of_a_blocker():
    out = ('[blocks B      ] m/pulse ("m/pulse" is soft blocking m/pipewire-1.6)\n'
           "  (m/pipewire-1.6-3:0/0.4::yoicore, installed) pulled in by\n"
           '    m/pipewire required by (m/songrec-0.8:0/0::yoicore, ebuild scheduled for merge) USE=""\n'
           '    m/pipewire:= required by (x/mutter-50-1:0/18::yoicore, installed) USE=""\n\n'
           "  (m/pulse-17.0-r2-2:0/0::yoicore, binary scheduled for merge) pulled in by\n"
           '    m/pulse required by (m/pulse-ctl-1.70-r1:0/0::yoicore, ebuild scheduled for merge) USE=""\n')
    assert ec.culprits(out, {"m/songrec", "m/pulse-ctl"}) == ["m/pulse-ctl"]
    assert ec.culprits(out, {"m/other"}) == []


def test_digits_in_a_name_are_no_version():
    for atom in ("media-fonts/font-adobe-100dpi", "=media-fonts/font-adobe-100dpi-1.0.4-r1", "media-fonts/font-adobe-100dpi:0"):
        assert ec.package(atom) == "media-fonts/font-adobe-100dpi"
    assert ec.package("=x11-libs/gtk+-3.24.5_p1-r2") == "x11-libs/gtk+"
