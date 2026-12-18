# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Unit tests for tools/import_gentoo.py helpers (licenses, eclass KEYWORDS)."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

import import_gentoo as ig  # noqa: E402

EBUILD = '''EAPI=8
LICENSE="GPL-2+ || ( MIT BSD ) ssl? ( openssl ) ${RUST_LICENSES}"
LICENSE+=" Unicode-3.0 )}"
KEYWORDS="~alpha amd64 arm64"
'''


def test_license_names_skips_operators_and_conditionals():
    assert ig.license_names(EBUILD) == ["GPL-2+", "MIT", "BSD", "openssl", "Unicode-3.0"]


def test_rewrite_eclass_keywords():
    text = 'foo\n: "${KEYWORDS:=~alpha amd64 arm ~x64-solaris}"\nbar\n'
    assert ig.rewrite_eclass_keywords(text) == 'foo\n: "${KEYWORDS:=amd64}"\nbar\n'


def test_copy_licenses(tmp_path):
    gentoo, repo = tmp_path / "gentoo", tmp_path / "repo"
    (gentoo / "licenses").mkdir(parents=True)
    (gentoo / "licenses" / "MIT").write_text("MIT text")
    repo.mkdir()
    copied, missing = ig.copy_licenses(["MIT", "Nope-1.0"], gentoo, repo)
    assert copied == ["MIT"] and missing == ["Nope-1.0"]
    assert (repo / "licenses" / "MIT").read_text() == "MIT text"
    # second run: nothing to copy
    assert ig.copy_licenses(["MIT"], gentoo, repo) == ([], [])


def test_sync_licenses(tmp_path):
    gentoo, repo = tmp_path / "gentoo", tmp_path / "repo"
    (gentoo / "licenses").mkdir(parents=True)
    for n in ("GPL-2+", "MIT", "BSD", "openssl", "Unicode-3.0"):
        (gentoo / "licenses" / n).write_text(n)
    pkg = repo / "app-misc" / "foo"
    pkg.mkdir(parents=True)
    (pkg / "foo-1.ebuild").write_text(EBUILD)
    copied, missing = ig.sync_licenses(gentoo, repo)
    assert sorted(copied) == sorted(["GPL-2+", "MIT", "BSD", "openssl", "Unicode-3.0"]) and not missing
