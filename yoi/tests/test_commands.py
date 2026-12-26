# SPDX-License-Identifier: GPL-2.0-only
"""U-YOI-1, U-YOI-2: verb -> exact Portage command line."""

import pytest

from yoi import commands
from yoi.commands import Options

DEFAULT = Options()


def test_install_default_binary_only_and_asks():
    assert commands.install(["app-editors/nano"], DEFAULT) == [
        "emerge", "--verbose", "--ask", "--getbinpkg", "--usepkgonly", "--binpkg-respect-use=y",
        "app-editors/nano"]


def test_install_yes_drops_ask():
    argv = commands.install(["nano"], Options(yes=True))
    assert "--ask" not in argv and argv[-1] == "nano"


def test_install_pretend_never_asks():
    argv = commands.install(["nano"], Options(pretend=True))
    assert "--pretend" in argv and "--ask" not in argv


def test_install_source_compiles_only_what_is_named():
    argv = commands.install(["nano", ">=app-misc/foo-1.2:0", "@set"], Options(source=True))
    assert "--usepkgonly" not in argv and "--getbinpkg" in argv and "--buildpkg=n" in argv
    assert [a for a in argv if "exclude" in a] == [
        "--usepkg-exclude=*/nano", "--usepkg-exclude=app-misc/foo"]
    assert argv[-3:] == ["nano", ">=app-misc/foo-1.2:0", "@set"]


def test_install_quiet():
    assert "--verbose" not in commands.install(["nano"], Options(verbose=False))


def test_install_requires_atoms():
    with pytest.raises(ValueError):
        commands.install([], DEFAULT)


def test_remove_uses_depclean_not_unmerge():
    argv = commands.remove(["app-editors/nano"], DEFAULT)
    assert argv == ["emerge", "--depclean", "--with-bdeps=n", "--verbose", "--ask", "app-editors/nano"]
    assert "--unmerge" not in argv and "-C" not in argv


def test_remove_requires_atoms():
    with pytest.raises(ValueError):
        commands.remove([], DEFAULT)


def test_sync():
    assert commands.sync() == ["emaint", "sync", "--auto"]


def test_update_steps_in_order():
    steps = commands.update(DEFAULT)
    assert [name for name, _ in steps] == ["sync", "world", "preserved-rebuild", "depclean"]
    world = dict(steps)["world"]
    assert world == ["emerge", "--update", "--deep", "--newuse", "--rebuilt-binaries",
                     "--rebuilt-binaries-timestamp=0", "--keep-going", "--verbose", "--ask",
                     "--getbinpkg", "--usepkgonly", "--binpkg-respect-use=y", "@world"]
    assert dict(steps)["preserved-rebuild"][-1] == "@preserved-rebuild"
    assert dict(steps)["depclean"] == ["emerge", "--depclean", "--with-bdeps=n", "--verbose", "--ask"]


def test_update_source_leaves_our_own_packages_alone():
    # Their source cannot be downloaded; it stopped the whole update.
    for source in (True, False):
        steps = dict(commands.update(Options(source=source)))
        for step in ("world", "preserved-rebuild"):
            assert ("--exclude=app-admin/yoi" in steps[step]) == source
    assert "--exclude=app-admin/yoi" not in commands.install(["app-admin/yoi"], Options(source=True))


def test_update_source_stops_at_a_failed_build():
    world = dict(commands.update(Options(source=True)))["world"]
    assert "--usepkgonly" not in world and "--keep-going" not in world


def test_depclean_keeps_the_running_kernel():
    assert commands.depclean(Options(yes=True), "6.18.68-dist") == [
        "emerge", "--depclean", "--with-bdeps=n",
        "--exclude=sys-kernel/vanilla-kernel:6.18.68", "--verbose"]


def test_update_no_sync():
    assert "sync" not in dict(commands.update(DEFAULT, do_sync=False))


def test_update_pretend_never_syncs():
    steps = dict(commands.update(Options(pretend=True)))
    assert "sync" not in steps
    assert all("--pretend" in argv for argv in steps.values())


def test_resume():
    assert commands.resume(Options(yes=True)) == ["emerge", "--resume", "--verbose"]


def test_search_fallback():
    assert commands.search_fallback("vim") == ["emerge", "--search", "vim"]
