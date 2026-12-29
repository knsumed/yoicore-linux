# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
import json
import re
import runpy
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
            "x11-libs/gtk+-3.24: /x: missing\n5 packages checked\n")
    slot = tmp_path / "var/db/pkg/x11-libs/gtk+-3.24/SLOT"
    slot.parent.mkdir(parents=True)
    slot.write_text("3/24\n")
    assert H["damaged"](text, tmp_path) == ["app-misc/a", "x11-libs/gtk+:3"]


def test_versions():
    kept = ("Earlier versions of the system:\n  1  2026-12-28 21:05  before the update of 12 packages\n"
            "  2  2026-12-29 18:20  before the update of 1 package\n\nTo go back to one: sudo yoi rollback NUMBER\n")
    found, running = H["versions"](kept)
    assert [v["id"] for v in found] == [2, 1] and running is None
    assert found[0] == {"id": 2, "date": "2026-12-29 18:20", "why": "before the update of 1 package"}
    assert H["versions"]("The system goes back to version 4: 2026-12-29 18:20  before\n") == ([], 4)
    assert H["versions"]("error: this system keeps no earlier versions\n") == ([], None)


@pytest.fixture
def ran(monkeypatch):
    calls = []
    waits = ("flock", "--timeout", "600", "/var/cache/yoi/.lock", "true")
    scope = H["main"].__globals__
    monkeypatch.setitem(scope, "run", lambda *a: a == waits or calls.append(a) or 0)
    monkeypatch.setitem(scope, "read", lambda *a: calls.append(a) or (0, ""))
    return calls


def test_only_known_actions(ran):
    for bad in ([], ["check", "x"], ["update", "--root=/tmp"], ["install"], ["install", "--unverified"],
                ["install", "a/b", "--root"], ["install", "@set"], ["install", "../x"], ["install", "a/b\n"],
                ["rollback"], ["rollback", "-1"], ["rollback", "x"], ["rollback", "²"], ["repair", "sound"], ["sh"]):
        assert H["main"](bad) == 2, bad
    assert ran == []
    assert H["main"](["install", "media-video/vlc", "x11-libs/gtk+"]) == 0
    assert H["main"](["rollback", "3"]) == 0
    assert ran == [("yoi", "--yes", "install", "media-video/vlc", "x11-libs/gtk+"), ("yoi", "--yes", "rollback", "3")]


def test_check_changes_nothing(ran, capsys):
    assert H["main"](["check"]) == 0
    assert all(c[:2] == ("yoi", "--dry-run") for c in ran)
    assert json.loads(capsys.readouterr().out) == {"updates": [], "versions": [], "running": None, "error": ""}


def test_policy_asks_for_a_password_but_to_look():
    text = (HERE / "org.yoicore.welcome.policy").read_text()
    actions = re.findall(r'<action id="org\.yoicore\.welcome\.(\w+)">.*?<allow_active>(\w+)<.*?argv1">(\w+)<', text, re.S)
    assert all(a == c for a, _, c in actions)
    assert {a for a, allow, _ in actions if allow == "yes"} == {"check"}
    assert {a for a, _, _ in actions} == {"check", "update", "install", "rollback", "repair"}
