# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
import close_deps as cd  # noqa: E402

GO_CYCLE = """
 * Error: circular dependencies:

(dev-lang/go-1.27.4:0/1.27.4::yoicore, ebuild scheduled for merge) depends on
 (dev-lang/go-1.27.4:0/1.27.4::yoicore, ebuild scheduled for merge) (buildtime)
"""

XZ_CYCLE = """
 * Error: circular dependencies:

(app-arch/xz-utils-5.8.1-r1:0/0::yoicore, ebuild scheduled for merge) depends on
 (dev-build/libtool-2.5.4:2/2::yoicore, ebuild scheduled for merge) (buildtime)
  (sys-devel/gnuconfig-20250710::yoicore, ebuild scheduled for merge) (buildtime)
   (app-portage/elt-patches-20250306::yoicore, ebuild scheduled for merge) (buildtime)
    (app-arch/xz-utils-5.8.1-r1:0/0::yoicore, ebuild scheduled for merge) (buildtime)
"""

USE_CHANGE = """
The following USE changes are necessary to proceed:
 (see "package.use" in the portage(5) man page for more details)
# required by net-print/libppd-2.1.1::yoicore[postscript]
>=app-text/ghostscript-gpl-10.08.1 cups
"""


def test_cycle_members():
    assert cd.cycle_members(GO_CYCLE) == {"dev-lang/go"}
    assert cd.cycle_members(XZ_CYCLE) == {"app-arch/xz-utils", "dev-build/libtool",
                                          "sys-devel/gnuconfig", "app-portage/elt-patches"}


def test_cycle_breakable_only_through_stage0():
    provided = {"app-arch/xz-utils", "sys-devel/gcc"}
    assert cd.cycle_breakable(XZ_CYCLE, provided)
    assert not cd.cycle_breakable(GO_CYCLE, provided)


def test_stage0_provided_reads_repo_list():
    provided = cd.stage0_provided()
    assert "sys-devel/gcc" in provided and "app-arch/xz-utils" in provided


def test_use_changes_block_resolution():
    assert cd.needs_use_changes(USE_CHANGE + XZ_CYCLE)
    assert not cd.needs_use_changes(XZ_CYCLE)


SLOT_CONFLICT = """
!!! Multiple package instances within a single package slot have been pulled
!!! into the dependency graph, resulting in a slot conflict:
dev-python/msgpack:0
"""


def test_slot_conflict_blocks_resolution():
    assert cd.needs_use_changes(SLOT_CONFLICT + XZ_CYCLE)


def test_resolved_packages_prefers_the_graph(tmp_path):
    out = "[ebuild  N     ] app-arch/xz-utils-5.8.1-r1::yoicore  USE=\"nls\"\n"
    assert cd.resolved_packages(out, tmp_path / "none") == ["app-arch/xz-utils-5.8.1-r1::yoicore"]
    graph = tmp_path / "depgraph.list"
    graph.write_text("app-arch/lzip-1.25::yoicore\napp-arch/xz-utils-5.8.1-r1::yoicore\n")
    assert cd.resolved_packages(out, graph) == ["app-arch/lzip-1.25::yoicore",
                                               "app-arch/xz-utils-5.8.1-r1::yoicore"]


PAM_CYCLE = """
 * Error: circular dependencies:

(sys-auth/elogind-255.24:0/0::yoicore, ebuild scheduled for merge) depends on
 (sys-libs/pam-1.7.4:0/0::yoicore, ebuild scheduled for merge) (buildtime, USE=pam)
  (sys-auth/elogind-255.24:0/0::yoicore, ebuild scheduled for merge) (buildtime, USE=elogind)

It might be possible to break this cycle
by applying the following change:
- sys-libs/pam-1.7.4 (Change USE: -elogind)

Note that this change can be reverted, once the package has been installed.
"""


def test_cycle_broken_by_bootstrap_use():
    # stage0 builds with bootstrap/portage/package.use.bootstrap (C44)
    assert cd.cycle_suggestions(PAM_CYCLE) == {("sys-libs/pam", "-elogind")}
    assert cd.cycle_breakable(PAM_CYCLE, set(), {("sys-libs/pam", "-elogind")})
    assert not cd.cycle_breakable(PAM_CYCLE, set(), set())
    assert not cd.cycle_breakable(GO_CYCLE, set(), {("sys-libs/pam", "-elogind")})
    assert ("sys-libs/pam", "-elogind") in cd.bootstrap_use()


def test_atom_to_cp_keeps_name_parts_that_look_like_versions():
    assert cd.atom_to_cp("media-fonts/font-adobe-75dpi") == "media-fonts/font-adobe-75dpi"
    assert cd.atom_to_cp(">=media-fonts/font-adobe-75dpi-1.0.4:0") == "media-fonts/font-adobe-75dpi"
    assert cd.atom_to_cp("=dev-libs/foo-1.2.3_rc1-r2") == "dev-libs/foo"
    assert cd.atom_to_cp("x11-libs/gtk+-3.24.5b") == "x11-libs/gtk+"


def test_culprits_names_the_failing_package_then_its_requirer():
    out = ('emerge: there are no ebuilds to satisfy "<dev-python/pathspec-1.1.0[python_targets_python3_14(-)?]".\n'
           '(dependency required by "app-admin/ansible-lint-26.3.0::yoicore" [ebuild])\n'
           '(dependency required by "app-admin/ansible-lint" [argument])\n')
    assert cd.culprits(out) == ["dev-python/pathspec", "app-admin/ansible-lint"]
    out = ("The ebuild selected to satisfy \"dev-python/foo\" has unmet requirements.\n"
           "- dev-python/foo-1.0::yoicore USE=\"-test\"\n")
    assert cd.culprits(out) == ["dev-python/foo"]


def test_allow_python314(tmp_path):
    eb = tmp_path / "a-1.ebuild"
    for old, new in (("python3_{11..13} pypy3", "python3_{11..14} pypy3"),
                     ("python3_13", "python3_{13..14}"),
                     ("python3_{12,13}", "python3_{12,13,14}")):
        eb.write_text(f"EAPI=8\nPYTHON_COMPAT=( {old} )\n")
        assert cd.allow_python314(eb)
        assert eb.read_text() == f"EAPI=8\n{cd.PYTHON_NOTE}PYTHON_COMPAT=( {new} )\n"
        assert not cd.allow_python314(eb)
    eb.write_text("PYTHON_COMPAT=( python3_{10..12} )\n")
    assert not cd.allow_python314(eb)
    assert cd.allow_python314(eb, 12) and "{10..14}" in eb.read_text()


def test_matches():
    assert cd.matches("~dev-ruby/activesupport-7.2.4[ruby_targets_ruby33(-)]", "7.2.4-r1")
    assert not cd.matches("~dev-ruby/activesupport-7.2.4", "7.2.40")
    assert cd.matches("<dev-python/pathspec-1.1.0[a(-)?]", "1.0.4")
    assert not cd.matches("<dev-python/pathspec-1.1.0", "1.1.0")
    assert cd.matches("=dev-ruby/rack-3.1*", "3.1.2") and not cd.matches("=dev-ruby/rack-3.1*", "3.10")
    assert cd.matches("dev-ruby/rack", "1")
