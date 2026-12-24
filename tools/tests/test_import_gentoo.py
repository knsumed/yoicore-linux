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


def _write(path: Path, text: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text)


def test_import_from_overlay_with_master(tmp_path):
    """An overlay package whose eclasses and licenses partly live in the master."""
    overlay, master, repo = tmp_path / "overlay", tmp_path / "gentoo", tmp_path / "repo"
    _write(overlay / "profiles" / "repo_name", "my-overlay\n")
    _write(overlay / "eclass" / "ov.eclass", "inherit base\n")
    _write(master / "eclass" / "base.eclass", '# base\n')
    _write(master / "licenses" / "MIT", "MIT text")
    _write(overlay / "app-misc" / "foo" / "foo-1.0.ebuild",
           'EAPI=8\ninherit ov\nLICENSE="MIT"\nKEYWORDS="~amd64"\n')
    (repo / "profiles").mkdir(parents=True)
    r = ig.import_package("app-misc/foo", overlay, repo, allow_testing=True, masters=[master])
    assert r["eclasses"] == ["base", "ov"] and r["source"] == "my-overlay"
    assert (repo / "eclass" / "base.eclass").exists() and (repo / "eclass" / "ov.eclass").exists()
    assert (repo / "licenses" / "MIT").read_text() == "MIT text"
    assert 'KEYWORDS="amd64"' in (repo / "app-misc" / "foo" / "foo-1.0.ebuild").read_text()
    assert "\tmy-overlay@" in (repo / "IMPORTS").read_text()


def test_missing_eclass_names_all_dirs(tmp_path):
    import pytest
    with pytest.raises(SystemExit, match="not found in .* or "):
        ig.eclass_closure(["nope"], [tmp_path / "a", tmp_path / "b"])


def test_inherited_conditional_chain():
    text = "[[ ${X} == yes ]] && inherit meson-multilib || inherit meson\n"
    assert ig.inherited(text) == ["meson-multilib", "meson"]


def test_import_copies_licenses_set_by_eclasses(tmp_path):
    """qt6-build sets LICENSE (FDL-1.3) itself; the ebuild never names it."""
    gentoo, repo = tmp_path / "gentoo", tmp_path / "repo"
    _write(gentoo / "eclass" / "qtlike.eclass", 'LICENSE="GPL-2 FDL-1.3"\n')
    _write(gentoo / "licenses" / "FDL-1.3", "FDL text")
    _write(gentoo / "licenses" / "GPL-2", "GPL text")
    _write(gentoo / "dev-qt" / "qtfoo" / "qtfoo-6.0.ebuild",
           'EAPI=8\ninherit qtlike\nKEYWORDS="amd64"\n')
    (repo / "profiles").mkdir(parents=True)
    ig.import_package("dev-qt/qtfoo", gentoo, repo)
    assert (repo / "licenses" / "FDL-1.3").read_text() == "FDL text"
    assert (repo / "licenses" / "GPL-2").exists()


def test_import_keeps_imports_lines_of_longer_names(tmp_path):
    """Importing x11-libs/xcb-util must not drop x11-libs/xcb-util-wm's line."""
    gentoo, repo = tmp_path / "gentoo", tmp_path / "repo"
    for v in ("0.4.1", "0.4.2"):
        _write(gentoo / "x11-libs" / "xcb-util" / f"xcb-util-{v}.ebuild",
               'EAPI=8\nLICENSE="MIT"\nKEYWORDS="amd64"\n')
    _write(gentoo / "licenses" / "MIT", "MIT text")
    (gentoo / "eclass").mkdir()
    (repo / "profiles").mkdir(parents=True)
    _write(repo / "IMPORTS",
           "# header\n"
           "x11-libs/xcb-util-0.4.1\tgentoo@old\t2026-01-01\n"
           "x11-libs/xcb-util-wm-0.4.2\tgentoo@old\t2026-01-01\n"
           "x11-libs/xcb-util-2fa-1.0\tgentoo@old\t2026-01-01\n")
    ig.import_package("x11-libs/xcb-util", gentoo, repo)
    lines = (repo / "IMPORTS").read_text().splitlines()
    assert "x11-libs/xcb-util-0.4.1\tgentoo@old\t2026-01-01" not in lines
    assert any(l.startswith("x11-libs/xcb-util-0.4.2\t") for l in lines)
    assert "x11-libs/xcb-util-wm-0.4.2\tgentoo@old\t2026-01-01" in lines
    assert "x11-libs/xcb-util-2fa-1.0\tgentoo@old\t2026-01-01" in lines
    assert lines[0] == "# header"


def test_testing_import_is_marked_in_imports(tmp_path):
    """A ~amd64 version imported with --allow-testing keeps a trace: column 4 'testing'."""
    gentoo, repo = tmp_path / "gentoo", tmp_path / "repo"
    _write(gentoo / "app-emulation" / "qemu" / "qemu-11.1.4.ebuild",
           'EAPI=8\nLICENSE="GPL-2"\nKEYWORDS="~amd64 ~arm64"\n')
    _write(gentoo / "app-misc" / "st" / "st-1.0.ebuild",
           'EAPI=8\nLICENSE="GPL-2"\nKEYWORDS="amd64"\n')
    _write(gentoo / "licenses" / "GPL-2", "GPL text")
    (gentoo / "eclass").mkdir()
    (repo / "profiles").mkdir(parents=True)
    r = ig.import_package("app-emulation/qemu", gentoo, repo, allow_testing=True)
    assert r["testing"] is True
    ig.import_package("app-misc/st", gentoo, repo)
    lines = (repo / "IMPORTS").read_text().splitlines()
    q = [l for l in lines if l.startswith("app-emulation/qemu-11.1.4\t")][0]
    s = [l for l in lines if l.startswith("app-misc/st-1.0\t")][0]
    assert q.split("\t")[3] == "testing" and len(s.split("\t")) == 3
    assert 'KEYWORDS="amd64"' in (repo / "app-emulation" / "qemu" / "qemu-11.1.4.ebuild").read_text()


def test_conditional_keywords_line():
    """qemu: KEYWORDS set behind a [[ ]] && guard is read and rewritten."""
    text = 'if [[ ${PV} == *9999* ]]; then\n\tinherit git-r3\nelse\n' \
           '\t[[ "${PV}" != *_rc* ]] && KEYWORDS="-alpha ~amd64 ~arm64"\nfi\n'
    assert ig.keywords(text) == ["-alpha", "~amd64", "~arm64"]
    assert '\t[[ "${PV}" != *_rc* ]] && KEYWORDS="amd64"\n' in ig.rewrite_keywords(text)


def test_is_live():
    assert ig.is_live("9999") and ig.is_live("1.2.9999-r1")
    assert not ig.is_live("9999.320.0-r1") and not ig.is_live("1.9")


def test_unkeyworded_prerelease():
    text = 'if [[ "${PV}" != *_rc* ]] ; then\n\tKEYWORDS="~amd64"\nfi\n'
    assert ig.unkeyworded_prerelease(text, "32.2_rc1")
    assert not ig.unkeyworded_prerelease(text, "32.1")
    assert not ig.unkeyworded_prerelease('KEYWORDS="~amd64"\n', "1_rc1")


def test_slot_forms():
    assert ig.ebuild_slot('SLOT="${PV:0:3}"\n', "2.13-r9") == "2.1"
    ff = 'FFMPEG_SUBSLOT=58.60.60\nSLOT="${_}/${FFMPEG_SUBSLOT}"\n'
    assert ig.ebuild_slot(ff, "6.1.6-r1", "ffmpeg-compat") == "6"
    assert ig.ebuild_slot(ff, "8.1", "ffmpeg") == "0"
