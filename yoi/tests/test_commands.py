# SPDX-License-Identifier: GPL-2.0-only
"""U-YOI-1, U-YOI-2: verb -> exact Portage command line."""

import pytest

from yoi import commands
from yoi.commands import Options

DEFAULT = Options()


def test_install_default_binary_first_and_asks():
    assert commands.install(["app-editors/nano"], DEFAULT) == [
        "emerge", "--verbose", "--ask", "--getbinpkg", "--binpkg-respect-use=y",
        "app-editors/nano"]


def test_install_yes_drops_ask():
    argv = commands.install(["nano"], Options(yes=True))
    assert "--ask" not in argv and argv[-1] == "nano"


def test_install_pretend_never_asks():
    argv = commands.install(["nano"], Options(pretend=True))
    assert "--pretend" in argv and "--ask" not in argv


def test_install_source_disables_binpkgs():
    argv = commands.install(["nano"], Options(source=True))
    assert "--usepkg=n" in argv and "--getbinpkg=n" in argv
    assert "--getbinpkg" not in argv


def test_install_quiet():
    assert "--verbose" not in commands.install(["nano"], Options(verbose=False))


def test_install_requires_atoms():
    with pytest.raises(ValueError):
        commands.install([], DEFAULT)


def test_remove_uses_depclean_not_unmerge():
    argv = commands.remove(["app-editors/nano"], DEFAULT)
    assert argv == ["emerge", "--depclean", "--verbose", "--ask", "app-editors/nano"]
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
    assert world[:5] == ["emerge", "--update", "--deep", "--newuse", "--with-bdeps=y"]
    assert world[-1] == "@world" and "--getbinpkg" in world
    assert dict(steps)["preserved-rebuild"][-1] == "@preserved-rebuild"
    assert dict(steps)["depclean"] == ["emerge", "--depclean", "--verbose", "--ask"]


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
