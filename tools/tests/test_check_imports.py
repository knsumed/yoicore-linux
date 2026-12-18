# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Unit tests for tools/check_imports.py."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

import check_imports as ci  # noqa: E402


def _w(path: Path, text: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text)


def test_problems(tmp_path):
    gentoo = "# Copyright 1999-2026 Gentoo Authors\nEAPI=8\n"
    _w(tmp_path / "x11-libs" / "xcb-util" / "xcb-util-0.4.1.ebuild", gentoo)
    _w(tmp_path / "x11-libs" / "xcb-util-wm" / "xcb-util-wm-0.4.2.ebuild", gentoo)
    _w(tmp_path / "app-admin" / "yoi" / "yoi-0.1.0.ebuild",
       "# Copyright 2026 yoiCore-linux contributors\nEAPI=8\n")
    _w(tmp_path / "IMPORTS", "# header\nx11-libs/xcb-util-0.4.1\tgentoo@x\t2026-12-18\n"
       "dev-libs/gone-1.0\tgentoo@x\t2026-12-18\n")
    assert ci.problems(tmp_path) == [
        "IMPORTS line without ebuild: dev-libs/gone-1.0",
        "ebuild without IMPORTS line: x11-libs/xcb-util-wm-0.4.2",
    ]


def test_clean(tmp_path):
    _w(tmp_path / "a-b" / "c" / "c-1.ebuild", "# Copyright Gentoo Authors\n")
    _w(tmp_path / "IMPORTS", "a-b/c-1\tgentoo@x\t2026-12-18\n")
    assert ci.problems(tmp_path) == [] and ci.main(["x", str(tmp_path)]) == 0
