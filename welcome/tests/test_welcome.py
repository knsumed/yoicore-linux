# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
import datetime
import json
import runpy
import types
from pathlib import Path

import pytest

pytest.importorskip("PyQt6.QtSvgWidgets")
W = runpy.run_path(str(Path(__file__).parent.parent / "yoi-welcome"))


def test_has(tmp_path):
    for p in ("media-video/vlc-3.0.21-r1", "media-gfx/gimp-arrow-brushes-20190407"):
        (tmp_path / "var/db/pkg" / p).mkdir(parents=True)
    assert W["has"]("media-video/vlc app-misc/x", tmp_path)
    assert not W["has"]("media-gfx/gimp", tmp_path)
    assert not W["has"]("www-client/firefox-bin", tmp_path)


def test_jobs():
    j = W["jobs"](["a/b c/d", "org.x.Y"])
    assert j[0][-3:] == ["install", "a/b", "c/d"] and j[1][-2:] == ["flathub", "org.x.Y"]
    assert len(W["jobs"](["org.x.Y"])) == 1
    for wheel, first in ((True, "flatpak"), (False, "pkexec")):
        W["jobs"].__globals__["administrator"] = lambda: wheel
        assert W["jobs"](["org.x.Y"])[0][0] == first


def test_found():
    text = "media-gfx/gimp 3.2.8\n    Editor\ndev-libs/x 1\n    Library\ngames-misc/y 2 [installed]\nmedia-sound/z 1\n    Z\n"
    assert W["found"](text, {"media-gfx/gimp"}) == [("y", "", "games-misc/y"), ("z", "Z", "media-sound/z")]
    text = "acct-group/git 0\napp-text/git-x 1\ndev-db/dbeaver-bin 2\ndev-python/thonny 1\ndev-ruby/git 3\n" \
           "dev-util/geany 2\ndev-util/geany-plugins 2\ndev-vcs/git 2\n"
    names = lambda *words: [source for _, _, source in W["found"](text, (), words)]
    assert names("geany") == ["dev-util/geany", "app-text/git-x"]
    assert names("git") == ["dev-vcs/git", "app-text/git-x"]
    assert names("thonny") == ["dev-python/thonny", "app-text/git-x"]
    assert names("dbeaver") == names("dbeaver-bin") == ["dev-db/dbeaver-bin", "app-text/git-x"]


def test_day():
    now = datetime.datetime(2026, 12, 29, 1, 0)
    assert W["day"]("2026-12-29 00:20", now) == "Today, 00:20"
    assert W["day"]("2026-12-28 23:59", now) == "Yesterday, 23:59"
    assert W["day"]("2026-12-02 08:05", now) == "2 December, 08:05"
    assert W["day"]("?", now) == "?"


def test_this_pc(tmp_path):
    text = ("Slot:\t00:02.0\nClass:\tVGA compatible controller\nVendor:\tIntel Corporation\nDevice:\tUHD Graphics 620\nDriver:\ti915\n\n"
            "Slot:\t00:1f.3\nClass:\tAudio device\nVendor:\tIntel Corporation\nDevice:\tX\n\n"
            "Slot:\t01:00.0\nClass:\t3D controller\nVendor:\tNVIDIA Corporation\nDevice:\tGA104 [GeForce RTX 3070]\nDriver:\tnvidia\n\n"
            "Slot:\t02:00.0\nClass:\tDisplay controller\nVendor:\tAdvanced Micro Devices, Inc. [AMD/ATI]\nDevice:\tNavi 10\n")
    module = tmp_path / "sys/module/nvidia"
    module.mkdir(parents=True)
    (module / "version").write_text("580.1\n")
    assert W["cards"](text, tmp_path) == [
        ("Intel UHD Graphics 620", "Driver: i915"), ("NVIDIA GeForce RTX 3070", "Driver: nvidia 580.1"),
        ("AMD/ATI Navi 10", "No driver: only a simple picture")]
    assert len(W["about_pc"]()) >= 6


def test_current_desktop():
    for says, key in (("KDE", "kde"), ("Budgie:GNOME", "budgie"), ("X-Cinnamon", "cinnamon"), ("GNOME", "gnome"), ("x", None)):
        assert W["current_desktop"]({"XDG_CURRENT_DESKTOP": says}) == key


def test_why():
    assert W["why"]("(1/2) x\nerror: no network\n") == "error: no network"
    assert W["why"]("") == "It stopped without a message."


def test_every_source_is_a_package_or_a_flathub_id():
    published = Path(__file__).parents[2] / "repo/yoicore"
    for _, _, source in W["APPS"] + W["GAMES"]:
        for word in source.split():
            assert (published / word).is_dir() if "/" in word else word.count(".") >= 2, word


@pytest.fixture
def window(monkeypatch):
    monkeypatch.setenv("QT_QPA_PLATFORM", "offscreen")
    monkeypatch.setitem(W["Window"].__init__.__globals__, "HELPER", "/nonexistent")
    app = W["QApplication"].instance() or W["QApplication"]([])
    yield W["Window"]()
    app.processEvents()


def shown(window):
    return (window.update_line.name.text(), not window.update_button.isHidden(), not window.restart_button.isHidden(),
            [b.text() for i in range(window.versions.count())
             for b in window.versions.itemAt(i).widget().findChildren(W["QPushButton"])])


def test_way_back(window):
    kept = [{"id": 2, "date": "2026-12-29 18:20", "why": "before going back to 1"}]

    def answer(**a):
        window.show_updates(0, json.dumps({"updates": [], "versions": kept, "running": None, "waiting": False, "error": "", **a}).encode())
        return shown(window)
    assert answer() == ("Your computer is up to date", True, False, ["Go back here"])
    assert answer(running=2, versions=[]) == ("You are in an earlier version of the system", False, True, ["Keep it"])
    # ext4
    assert answer(versions=[]) == ("Your computer is up to date", True, False, [])
    assert "btrfs" in window.versions.itemAt(0).widget().text()
    # Went back, closed and opened again: nothing here may undo the choice.
    assert answer(waiting=True) == ("Restart to finish going back", False, True, [])
    window.checked = False
    window.look_for_updates()
    assert shown(window)[0] == "Restart to finish going back"


def test_updates_that_wait(window):
    line = "2 updates have to wait: a/b has no new build yet (try again in some days)"

    def answer(**a):
        window.show_updates(0, json.dumps({"updates": [], "left_out": line, "versions": [], "running": None, "error": "", **a}).encode())
        return shown(window)[0], window.update_line.what.text()
    assert answer() == ("Not all is up to date", line)
    assert answer(updates=["x"]) == ("1 update is ready", f"x\n{line}")
    window.restart = True
    assert answer() == ("The updates are installed", f"Restart when you want to finish\n{line}")
    assert answer(left_out="") == ("Your computer is up to date", "Restart when you want to finish")


def test_updated():
    installed, nothing, waits = ":: 2 packages installed\n", "everything is up to date\n", "1 update has to wait: x\n"
    assert W["updated"](installed) and W["updated"](installed + waits) and W["updated"](":: 1 package installed\n")
    # What comes after is from the sets or from `yoi install`.
    assert not W["updated"](nothing + installed) and not W["updated"](waits + installed) and not W["updated"]("error: x\n")


def test_restart_after_an_installation(window, monkeypatch):
    """Only when the update before it installed something."""
    asked = []
    monkeypatch.setattr(window, "ask", lambda *a: asked.append(a) and False)
    monkeypatch.setattr(window, "start", lambda doing, commands, after, finished: after(True))
    for text, restart in (("everything is up to date\n:: 1 package installed\n", False),
                          (":: 3 packages installed\n:: 1 package installed\n", True)):
        window.results = [("pkexec", 0, text)]
        window.install(["a/b"])
        assert window.restart == restart and len(asked) == int(restart)
    window.restart = False
    window.results = [("pkexec", 0, "1 update has to wait: x\n"), ("flatpak", 0, "")]
    window.update_all()
    assert not window.restart


def test_the_window_says_that_it_updates_first(window):
    def says(ticked):
        window.ticked = ticked
        window.refresh_buttons()
        return window.picked[0][0].text()
    assert says({"a/b": "B"}) == "1 selected: B\nThe computer comes up to date first."
    assert says({"org.x.Y": "Y"}) == "1 selected: Y"


def test_flatpak_after_a_new_driver(window, monkeypatch, tmp_path):
    assert W["gl_drivers"](tmp_path) is None
    module = tmp_path / "sys/module/nvidia/version"
    module.parent.mkdir(parents=True)
    module.write_text("595.71.05\n")
    assert W["gl_drivers"](tmp_path) is None
    driver = tmp_path / "var/db/pkg/x11-drivers/nvidia-drivers-595.71.05-r3"
    driver.mkdir(parents=True)
    assert W["gl_drivers"](tmp_path) is None
    driver.rename(driver.with_name("nvidia-drivers-595.112.07-r1"))
    want = "nvidia-595-112-07:nvidia-595-71-05:default:host"
    assert W["gl_drivers"](tmp_path) == want

    # Known only when its turn comes: the update before it brings the driver.
    flatpak = tmp_path / "flatpak"
    flatpak.write_text(f'#!/bin/sh\necho "$1 $FLATPAK_GL_DRIVERS" >> {tmp_path}/ran\n')
    flatpak.chmod(0o755)
    monkeypatch.setenv("PATH", str(tmp_path), prepend=":")
    scope = W["gl_drivers"].__globals__
    before = window.start
    drivers = iter([want, want])
    monkeypatch.setitem(scope, "gl_drivers", lambda: next(drivers))
    before("Installing", [["echo", ":: 1 package installed"]], lambda ok: None, "")
    for _ in range(500):
        W["QApplication"].instance().processEvents()
        if window.process is None:
            break
        window.process.waitForFinished(20)
    assert (tmp_path / "ran").read_text() == f"update {want}\n"


def test_search(window, monkeypatch, tmp_path):
    """Games too, and a search that fails does not say that there is no such program."""
    yoi = tmp_path / "yoi"
    monkeypatch.setenv("PATH", str(tmp_path))

    def search(words, body):
        yoi.write_text(f"#!/bin/sh\n{body}\n")
        yoi.chmod(0o755)
        window.search.setText(words)
        window.show_apps()
        names = [window.app_grid.itemAt(i).widget().source for i in range(window.app_grid.count())]
        return names, "" if window.no_apps.isHidden() else window.no_apps.text()
    assert search("steam", "echo games-util/steamtinkerlaunch 1") == (["com.valvesoftware.Steam", "games-util/steamtinkerlaunch"], "")
    assert search("mangohud", "echo games-util/mangohud 1") == (["games-util/mangohud"], "")
    assert search("zzz", "echo error: broken list >&2; exit 1")[1].startswith("The list of programs cannot be read")
    nothing = "error: no package has zzz in its name or description"
    assert search("zzz", f"echo {nothing} >&2; exit 1") == ([], "No app has this name.")
    yoi.unlink()
    window.show_apps()
    assert window.no_apps.text().startswith("The list of programs cannot be read")
    window.search.setText("")
    window.show_apps()
    assert window.app_grid.count() == len(W["APPS"])


def test_no_description_is_cut(window):
    """Two columns, or one in a narrow window (half of the screen of a tiling desktop)."""
    window.ticked = {W["APPS"][0][2]: W["APPS"][0][0]}
    window.show_apps()
    window.open("apps")
    window.show()
    app = W["QApplication"].instance()
    for width, columns in ((900, 2), (749, 1), (640, 1), (750, 2)):
        window.resize(width, 640)
        for _ in range(3):
            app.processEvents()
        cards = [window.app_grid.itemAt(n).widget() for n in range(window.app_grid.count())]
        assert [c.source for c in cards] == [a[2] for a in W["APPS"]]
        assert window.app_grid.itemAtPosition(0, 1) is (None if columns == 1 else window.app_grid.itemAt(1))
        assert cards[0].box.isChecked()
        for text in (t for c in cards for t in c.findChildren(W["QLabel"])):
            assert text.height() >= text.heightForWidth(text.width()), (width, text.text())
        area = cards[0].parent().parent().parent()
        assert area.horizontalScrollBar().maximum() == 0, width


def test_no_restart_during_an_installation(window):
    for busy in (object(), None):
        window.process = busy
        window.refresh_buttons()
        assert window.restart_button.isEnabled() == (busy is None)


def test_pantheons_welcome_comes_first(monkeypatch):
    ours = W["after_desktops_own"]
    found, slept = [0, 0, 1], []
    monkeypatch.setattr(ours.__globals__["subprocess"], "run", lambda *a, **k: types.SimpleNamespace(returncode=found.pop(0)))
    monkeypatch.setattr(ours.__globals__["time"], "sleep", slept.append)
    monkeypatch.setenv("XDG_CURRENT_DESKTOP", "KDE")
    ours()
    assert slept == [] and len(found) == 3
    monkeypatch.setenv("XDG_CURRENT_DESKTOP", "Pantheon")
    ours()
    assert found == [] and len(slept) == 3
