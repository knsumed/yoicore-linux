# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
import ast
import json
import re
import runpy
import subprocess
import sys
from pathlib import Path

import pytest

HERE = Path(__file__).parent.parent
H = runpy.run_path(str(HERE / "yoi-welcome-helper"))


def test_updates():
    text = """:: downloading the package list from 28 binhost(s)
   21574 packages

Packages (3):
  app-misc/fastfetch-2.73.1-r3  (was 2.73.1-r2)
  media-libs/x264-0.0.20250910
  dev-util/opencl-headers-2026.05.29

Removed, because a new package blocks them:
  app-misc/old-1  (blocked by app-misc/new-2)
"""
    assert H["updates"](text) == ["fastfetch", "x264", "opencl-headers"]
    assert H["updates"](":: everything is up to date\n") == []


def test_damaged(tmp_path):
    text = ("app-misc/a-1.2-r3: /usr/bin/a: missing\napp-misc/a-1.2-r3: /usr/bin/b: changed\n"
            "x11-libs/gtk+-3.24: /x: missing\napp-misc/c-1: file list: its entry in /var/db/pkg is damaged\n"
            "9 packages checked; 2 files can only be read by root: sudo yoi check\n"
            "error: 4 files are not as installed (sudo yoi --reinstall install NAME repairs a package)\n")
    slot = tmp_path / "var/db/pkg/x11-libs/gtk+-3.24/SLOT"
    slot.parent.mkdir(parents=True)
    slot.write_text("3/24\n")
    broken = tmp_path / "var/db/pkg/app-misc/c-1/SLOT"
    broken.parent.mkdir(parents=True)
    for garbage in b"\xff\xfe", bytes(4):      # zeros cannot be in a command
        broken.write_bytes(garbage)
        assert H["damaged"](text, tmp_path) == ["app-misc/a", "app-misc/c", "x11-libs/gtk+:3"]


def test_versions():
    kept = ("Earlier versions of the system:\n  1  2026-12-28 21:05  before the update of 12 packages\n"
            "  2  2026-12-29 18:20  before the update of 1 package\n\nTo go back to one: sudo yoi rollback NUMBER\n")
    found, running = H["versions"](kept)
    assert [v["id"] for v in found] == [2, 1] and running is None
    assert found[0] == {"id": 2, "date": "2026-12-29 18:20", "why": "before the update of 1 package"}
    assert H["versions"]("The system goes back to version 4: 2026-12-29 18:20  before\n") == ([], 4)
    assert H["versions"]("error: this system keeps no earlier versions\n") == ([], None)


@pytest.fixture
def ran(monkeypatch, tmp_path):
    calls = []
    waits = ("flock", "--timeout", "600", "/var/cache/yoi/.lock", "true")
    scope = H["main"].__globals__
    monkeypatch.setitem(scope, "LOCK", tmp_path / "lock")
    monkeypatch.setitem(scope, "run", lambda *a: a == waits or calls.append(a) or 0)
    monkeypatch.setitem(scope, "show", lambda *a: calls.append(a) or 0)
    monkeypatch.setitem(scope, "read", lambda *a: calls.append(a) or (0, ""))
    return calls


@pytest.mark.parametrize("window", [True, False])
def test_yoi_goes_on_without_the_window(tmp_path, window):
    """Nor does a program that an install script left running keep the helper waiting."""
    script = f"sleep 20 & for i in 1 2 3; do echo $i; sleep .1; done; touch {tmp_path}/done; exit 3"
    code = f"import runpy, sys; sys.exit(runpy.run_path({str(HERE / 'yoi-welcome-helper')!r})['show']('sh', '-c', {script!r}))"
    with subprocess.Popen([sys.executable, "-c", code], stdout=subprocess.PIPE) as p:
        if window:
            assert p.stdout.read() == b"1\n2\n3\n"
        else:
            p.stdout.close()
        assert p.wait(timeout=10) == 3
    assert (tmp_path / "done").exists()


def test_only_known_actions(ran):
    for bad in ([], ["check", "x"], ["update", "--root=/tmp"], ["install"], ["install", "--unverified"],
                ["install", "a/b", "--root"], ["install", "@set"], ["install", "../x"], ["install", "a/b\n"],
                ["rollback"], ["rollback", "-1"], ["rollback", "x"], ["rollback", "²"], ["repair", "sound"], ["desktop"],
                ["desktop", "x"], ["desktop", "kde", "x"], ["sh"]):
        assert H["main"](bad) == 2, bad
    assert ran == []
    assert H["main"](["install", "media-video/vlc", "x11-libs/gtk+"]) == 0
    assert H["main"](["rollback", "3"]) == 0
    assert ran == [("yoi", "--yes", "update"), ("yoi", "--yes", "install", "media-video/vlc", "x11-libs/gtk+"),
                   ("yoi", "--yes", "rollback", "3")]


def test_install(ran, monkeypatch):
    """Nothing is installed on a system that could not be updated; virtual machines need their service."""
    update, install = ("yoi", "--yes", "update"), ("yoi", "--yes", "install", "app-emulation/virt-manager", "a/b")
    assert H["main"](["install", *install[3:]]) == 0
    assert ran == [update, install, ("rc-update", "add", "libvirtd", "default"), ("rc-service", "libvirtd", "start")]
    for fails, left in (("update", [update]), ("install", [update, install])):
        ran.clear()
        monkeypatch.setitem(H["main"].__globals__, "show", lambda *a: ran.append(a) or int(fails in a))
        assert H["main"](["install", *install[3:]]) == 1
        assert ran == left


def test_check_changes_nothing(ran, capsys):
    assert H["main"](["check"]) == 0
    assert all(c[:2] == ("yoi", "--dry-run") for c in ran)
    assert json.loads(capsys.readouterr().out) == {
        "updates": [], "left_out": "", "versions": [], "running": None, "waiting": False, "error": ""}


@pytest.mark.parametrize("steps", ["", "\nPackages (1):\n  app-misc/a-2  (was 1)\n"])
def test_check_says_what_is_left_out(ran, monkeypatch, capsys, steps):
    line = "2 updates have to wait: net-p2p/x is no longer in the repository (sudo yoi remove net-p2p/x)"
    text = f"{steps}note: dev-libs/icu-79 is left out: why\n{line}\nnote: nothing needs 3 of the installed packages any more\n"
    monkeypatch.setitem(H["main"].__globals__, "read", lambda *a: (0, "" if "rollback" in a else text))
    assert H["main"](["check"]) == 0
    answer = json.loads(capsys.readouterr().out)
    assert answer["left_out"] == line and answer["error"] == "" and answer["updates"] == ["a"] * bool(steps)


def test_check_after_going_back(ran, monkeypatch, capsys):
    """The system that runs is a version now; choosing it again would undo the choice."""
    text = """The system goes back at the next start: restart the computer.

Earlier versions of the system:
  1  2026-12-28 21:05  before the update of 12 packages
  2  2026-12-29 18:20  before going back to 1
"""
    monkeypatch.setitem(H["main"].__globals__, "read", lambda *a: (0, text if "rollback" in a else ""))
    assert H["main"](["check"]) == 0
    answer = json.loads(capsys.readouterr().out)
    assert answer["waiting"] and answer["running"] is None and len(answer["versions"]) == 2


def test_repair_packages(ran, monkeypatch, capsys):
    """One package that cannot be installed does not keep the others damaged."""
    broken = {"app-misc/a", "dev-lang/lua"}
    scope = H["main"].__globals__

    def run(*args):
        ran.append(args)
        if "install" in args and args != ("yoi", "--yes", "--reinstall", "install", "app-misc/a"):
            return 1
        if "install" in args:
            broken.discard("app-misc/a")
        return 0
    monkeypatch.setitem(scope, "run", run)
    monkeypatch.setitem(scope, "show", run)
    monkeypatch.setitem(scope, "read", lambda *a: (1, "".join(f"{p}-1: /x: missing\n" for p in broken)))
    assert H["main"](["repair", "packages"]) == 1
    assert capsys.readouterr().out == "error: still damaged: dev-lang/lua\n"
    broken.clear()
    ran.clear()
    assert H["main"](["repair", "packages"]) == 0
    assert [a for a in ran if a[0] == "yoi"] == [("yoi", "--yes", "update")]


def test_desktop(ran, monkeypatch, tmp_path):
    """Its login screen replaces the other, and nothing changes if it was not installed."""
    monkeypatch.setitem(H["login_screen"].__globals__, "run", lambda *a: ran.append(a) or 0)
    greetd = tmp_path / "etc/greetd/config.toml"
    monkeypatch.setenv("PKEXEC_UID", "1")    # some user
    assert H["login_screen"]("sway", tmp_path) == 0
    groups = {a[-1]: a[-2] for a in ran if a[0] == "usermod"}
    assert groups.pop("greetd") == "seat,video,input" and list(groups.values()) == ["seat,video"]
    assert 'command = "tuigreet ' in greetd.read_text()
    assert ("rc-update", "add", "greetd", "default") in ran and ("rc-update", "del", "display-manager", "default") in ran
    assert H["login_screen"]("advina", tmp_path) == 0
    assert "advina-compositor" in greetd.read_text() and "tuigreet" in greetd.with_name("config.toml.old").read_text()
    ran.clear()
    assert H["login_screen"]("kde", tmp_path) == 0
    assert 'DISPLAYMANAGER="sddm"' in (tmp_path / "etc/conf.d/display-manager").read_text()
    assert "wayland-sessions/plasma" in (tmp_path / "var/lib/sddm/state.conf").read_text()
    assert ("rc-update", "del", "greetd", "default") in ran and ("rc-update", "add", "display-manager", "default") in ran
    ran.clear()
    monkeypatch.setitem(H["main"].__globals__, "show", lambda *a: ran.append(a) or int("install" in a))
    for card, hardware in ((True, "@yoicore-hardware"), (False, "@yoicore-hardware-common")):
        ran.clear()
        monkeypatch.setitem(H["main"].__globals__, "nvidia_card", lambda card=card: card)
        assert H["main"](["desktop", "gnome"]) == 1
        assert [a for a in ran if a[0] != "flock"] == [("yoi", "--yes", "update"), ("yoi", "--yes", "install",
                                                        "@yoicore-desktop-gnome", hardware, "sys-apps/flatpak")]


def test_the_card_of_nvidia_and_not_its_sound_or_another_card(tmp_path):
    for i, (vendor, kind) in enumerate([("0x10de", "0x040300"), ("0x8086", "0x030000")]):
        (d := tmp_path / f"sys/bus/pci/devices/{i}").mkdir(parents=True)
        (d / "vendor").write_text(vendor + "\n")
        (d / "class").write_text(kind + "\n")
    assert not H["nvidia_card"](tmp_path)
    (tmp_path / "sys/bus/pci/devices/0/class").write_text("0x030200\n")     # a laptop's second card
    assert H["nvidia_card"](tmp_path)


def test_desktops_are_those_of_the_window_and_the_installer(monkeypatch):
    window = re.search(r"^DESKTOPS = (\[.*?^\])", (HERE / "yoi-welcome").read_text(), re.S | re.M)
    assert {d[0]: d[3] for d in ast.literal_eval(window[1])} == {k: s for k, (_, s) in H["DESKTOPS"].items()}
    monkeypatch.syspath_prepend(str(HERE.parent / "installer"))
    from yoi_installer import plan, steps
    for name, (login, session) in H["DESKTOPS"].items():
        assert plan.DESKTOPS[name][1] == {"advina": "greetd", "tuigreet": "greetd"}.get(login, login)
        assert login == "gdm" or session == "plasma" or session == steps.SESSIONS.get(name, name)
    assert H["HARDWARE_SERVICES"] == steps.HARDWARE_SERVICES
    lines = lambda text: [line for line in text.splitlines() if line and line[0] != "#"]  # noqa: E731
    for login, text in (("advina", steps.GREETD_CONFIG), ("tuigreet", steps.TUIGREET_CONFIG), ("cosmic-greeter", steps.COSMIC_CONFIG)):
        more, command, user = H["GREETERS"][login]
        assert lines(H["GREETD"].format(more=more, command=command, user=user)) == lines(text)


def test_policy_asks_for_a_password_but_to_look():
    text = (HERE / "org.yoicore.welcome.policy").read_text()
    actions = re.findall(r'<action id="org\.yoicore\.welcome\.(\w+)">.*?<allow_active>(\w+)<.*?argv1">(\w+)<', text, re.S)
    assert all(a == c for a, _, c in actions)
    assert {a for a, allow, _ in actions if allow == "yes"} == {"check"}
    assert {a for a, _, _ in actions} == {"check", "update", "install", "rollback", "repair", "desktop"}
