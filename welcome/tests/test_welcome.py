# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
import datetime
import runpy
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


def test_found():
    text = "media-gfx/gimp 3.2.8\n    Editor\ndev-libs/x 1\n    Library\ngames-misc/y 2 [installed]\nmedia-sound/z 1\n    Z\n"
    assert W["found"](text, {"media-gfx/gimp"}) == [("y", "", "games-misc/y"), ("z", "Z", "media-sound/z")]


def test_day():
    now = datetime.datetime(2026, 12, 29, 1, 0)
    assert W["day"]("2026-12-29 00:20", now) == "Today, 00:20"
    assert W["day"]("2026-12-28 23:59", now) == "Yesterday, 23:59"
    assert W["day"]("2026-12-02 08:05", now) == "2 December, 08:05"
    assert W["day"]("?", now) == "?"


def test_why():
    assert W["why"]("(1/2) x\nerror: no network\n") == "error: no network"
    assert W["why"]("") == "It stopped without a message."


def test_every_source_is_a_package_or_a_flathub_id():
    published = Path(__file__).parents[2] / "repo/yoicore"
    for _, _, source in W["APPS"] + W["GAMES"]:
        for word in source.split():
            assert (published / word).is_dir() if "/" in word else word.count(".") >= 2, word
