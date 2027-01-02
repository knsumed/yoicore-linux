# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Unit tests for tools/watch.py."""

import io
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

import watch  # noqa: E402


def _ebuild(tree: Path, cpv: str, keywords: str = "amd64", slot: str = "0") -> None:
    cat, pf = cpv.split("/")
    path = tree / cat / pf.split("-")[0] / f"{pf}.ebuild"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(f'EAPI=8\nSLOT="{slot}"\nKEYWORDS="{keywords}"\n')


def _glsa(tree: Path, number: str, name: str, ranges: str) -> None:
    path = tree / f"metadata/glsa/glsa-{number}.xml"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(f'<glsa id="{number}"><title>Bad</title><affected>'
                    f'<package name="{name}" arch="*">{ranges}</package></affected></glsa>')


def _run(tmp_path, capsys):
    rc = watch.main([str(tmp_path / "gentoo"), str(tmp_path / "guru"), "--repo", str(tmp_path / "repo"),
                     "--kernels", str(tmp_path / "releases.json")])
    return rc, capsys.readouterr().out


def test_report(tmp_path, capsys):
    ours, gentoo, guru = tmp_path / "repo", tmp_path / "gentoo", tmp_path / "guru"
    for cpv in ("app-misc/same-1-r1", "app-misc/old-1", "app-misc/lost-1", "app-misc/name-1", "app-misc/hole-1.5"):
        _ebuild(ours, cpv)
    _ebuild(ours, "app-misc/slots-1.2", slot="1")
    _ebuild(ours, "sys-kernel/own-1")  # not imported: nothing to compare with
    _ebuild(gentoo, "app-misc/same-1-r5")
    _ebuild(gentoo, "app-misc/old-2")
    _ebuild(gentoo, "app-misc/old-3", "~arm64")
    _ebuild(gentoo, "app-misc/hole-1.5")
    _ebuild(guru, "app-misc/slots-1.10", "~amd64", "1")
    _ebuild(guru, "app-misc/slots-2", "~amd64", "2")
    source = {"slots-1.2": "guru"}
    (ours / "IMPORTS").write_text("# header\n" + "".join(
        f"app-misc/{p}\t{source.get(p, 'gentoo')}@abc\t2026-12-24\n"
        for p in ("same-1-r1", "old-1", "lost-1", "name-1", "hole-1.5", "slots-1.2")))
    (gentoo / "profiles/updates").mkdir(parents=True)
    (gentoo / "profiles/updates/1Q-2026").write_text("move app-misc/other app-misc/last\n")
    (gentoo / "profiles/updates/4Q-2025").write_text("slotmove app-misc/lost 0 1\nmove app-misc/name app-misc/other\n")
    _glsa(gentoo, "202601-01", "app-misc/hole", '<unaffected range="ge">1.6</unaffected><vulnerable range="lt">1.6</vulnerable>')
    _glsa(gentoo, "202601-02", "app-misc/old", '<vulnerable range="lt">1</vulnerable>')
    (tmp_path / "releases.json").write_text(json.dumps({"releases": []}))
    rc, text = _run(tmp_path, capsys)
    assert rc == 1
    assert "6 recipes compared: 1 urgent, 2 behind, 0 newer in testing, 1 renamed, 1 removed upstream." in text
    assert "- app-misc/hole 1.5: security advisory [202601-01]" in text
    assert "- app-misc/old 1: 2\n- app-misc/slots 1.2: 1.10\n" in text
    assert "- app-misc/lost 1\n" in text
    assert "## Renamed upstream (1)\n\n- app-misc/name 1: `move app-misc/name app-misc/last` (" in text


def test_newer_versions_that_gentoo_still_tests(tmp_path, capsys):
    ours, gentoo = tmp_path / "repo", tmp_path / "gentoo"
    for cpv in ("net-misc/curl-8.23.0-r1", "app-misc/tool-1", "app-misc/fresh-3"):
        _ebuild(ours, cpv)
        _ebuild(gentoo, cpv)
    _ebuild(gentoo, "net-misc/curl-8.24.0", "~amd64")
    _ebuild(gentoo, "app-misc/tool-2", "~amd64")
    _ebuild(gentoo, "app-misc/tool-3", "~amd64", slot="3")
    _ebuild(gentoo, "app-misc/fresh-2", "~amd64")
    (ours / "IMPORTS").write_text("app-misc/tool-1\tgentoo@abc\t2026-12-24\napp-misc/fresh-3\tgentoo@abc\t2026-12-24\n")
    _glsa(gentoo, "202601-01", "app-misc/other", "")
    (tmp_path / "releases.json").write_text(json.dumps({"releases": []}))
    rc, text = _run(tmp_path, capsys)
    assert rc == 0 and "## Newer, still testing in Gentoo (1)\n\n- app-misc/tool 1: 2\n" in text
    with (ours / "IMPORTS").open("a") as f:
        f.write("net-misc/curl-8.23.0-r1\tgentoo@abc\t2026-12-24\n")
    rc, text = _run(tmp_path, capsys)
    assert rc == 1 and "## Urgent (1)\n\n- net-misc/curl 8.23.0-r1: 8.24.0\n" in text


def test_kernel():
    def releases(version, eol=False):
        return {"releases": [{"moniker": "mainline", "version": "7.4", "iseol": False},
                             {"moniker": "longterm", "version": version, "iseol": eol}]}
    assert watch.kernel("6.18.68", releases("6.18.71")) == "6.18.71"
    assert watch.kernel("6.18.71", releases("6.18.71")) is None
    assert "no longer maintained" in watch.kernel("6.18.71", releases("6.18.71", True))
    assert "no longer listed" in watch.kernel("6.18.71", releases("6.1.180"))


def test_packages_compared_with_their_authors(tmp_path, capsys, monkeypatch):
    _ebuild(tmp_path / "repo", "app-office/libreoffice-bin-25.8.7-r1")
    (tmp_path / "repo/app-office/libreoffice").rename(tmp_path / "repo/app-office/libreoffice-bin")
    (tmp_path / "repo/IMPORTS").write_text("app-office/libreoffice-bin-25.8.7-r1\tgentoo@abc\t2026-12-24\n")
    _glsa(tmp_path / "gentoo", "202601-01", "app-misc/other", "")
    (tmp_path / "releases.json").write_text(json.dumps({"releases": []}))
    pages = {
        "documentfoundation": b'<a href="/libreoffice/">Up</a><a href="9.8.7/">9.8.7/</a><a href="25.8.7/">25.8.7/</a>',
        "waterfox": b"1 refs/tags/2020.10-current\n1 refs/tags/6.7.9\n1 refs/tags/6.7.11\n1 refs/tags/6.8.0-beta.1\n",
        "zen": b"1 refs/tags/1.9.1b\n1 refs/tags/1.28b\n1 refs/tags/1.28b^{}\n1 refs/tags/twilight-1\n",
    }
    monkeypatch.setattr(watch.urllib.request, "urlopen",
                        lambda url, timeout: io.BytesIO(next(page for name, page in pages.items() if name in url)))
    assert watch.newest_of_authors("www-client/waterfox-bin") == "6.7.11"
    assert watch.newest_of_authors("www-client/zen-bin") == "1.28b"
    rc, text = _run(tmp_path, capsys)
    assert rc == 0 and "1 recipes compared: 0 urgent" in text
    pages["documentfoundation"] += b'<a href="26.8.4/">26.8.4/</a>'
    rc, text = _run(tmp_path, capsys)
    assert rc == 1 and "- app-office/libreoffice-bin 25.8.7-r1: 26.8.4\n" in text


def test_version_repaired_here_does_not_fail_the_run(tmp_path, capsys, monkeypatch):
    _ebuild(tmp_path / "repo", "app-text/calibre-8.15.0-r1")
    (tmp_path / "repo/IMPORTS").write_text("")
    _glsa(tmp_path / "gentoo", "202601-01", "app-misc/other", "")
    (tmp_path / "releases.json").write_text(json.dumps({"releases": []}))
    monkeypatch.setattr(watch.urllib.request, "urlopen",
                        lambda url, timeout: io.BytesIO(b"1 refs/tags/v8.15.0\n1 refs/tags/v9.21.0\n1 refs/tags/v9.21.0^{}\n"))
    rc, text = _run(tmp_path, capsys)
    assert rc == 0 and "- app-text/calibre 8.15.0-r1: 9.21.0\n" in text
    (tmp_path / "repo/app-text/calibre/calibre-8.15.0-r1.ebuild").rename(tmp_path / "repo/app-text/calibre/calibre-9.20.0.ebuild")
    rc, text = _run(tmp_path, capsys)
    assert rc == 1 and "- app-text/calibre 9.20.0: 9.21.0\n" in text


def test_long_term_branches_stay_on_their_branch(monkeypatch):
    page = b'<a href="blender-4.5.9.tar.xz">x</a><a href="blender-4.5.18.tar.xz">x</a><a href="blender-5.3.0.tar.xz">x</a>'
    monkeypatch.setattr(watch.urllib.request, "urlopen", lambda url, timeout: io.BytesIO(page))
    assert watch.newest_of_authors("media-gfx/blender") == "4.5.18"
    page = b"1 refs/tags/openssl-3.5.10\n1 refs/tags/openssl-3.5.9\n1 refs/tags/openssl-4.1.1\n"
    assert watch.newest_of_authors("dev-libs/openssl") == "3.5.10"


def test_repairs_of_the_c_library(tmp_path):
    for ver in ("2.43-r8", "2.43-r9", "2.44-r1"):
        _ebuild(tmp_path, f"sys-libs/glibc-{ver}")
    glibc = tmp_path / "sys-libs/glibc"
    assert watch.repairs(glibc, "2.43-r8") == "2.43-r9"
    assert watch.repairs(glibc, "2.43-r9") is None
    assert "no longer" in watch.repairs(glibc, "2.42-r1")


def test_signing_keys_are_extended_six_months_before():
    keys = "pub:-:255:22:AAAA:1:::-:::cSC:\nsub:-:255:22:BBBB:1:1829625870:::::s:\nsub:-:255:22:CCCC:1::::::s:"
    assert watch.expiring(keys, 1829625870 - 200 * 86400) == []
    assert "BBBB: extend it before 2027-12-24" in watch.expiring(keys, 1829625870 - 100 * 86400)[0]


def test_flathub_key():
    ours = "Url=https://x/\nGPGKey=AAAA\n"
    assert watch.flathub_key(ours, "GPGKey=AAAA\r\nUrl=https://y/") == []
    assert len(watch.flathub_key(ours, "GPGKey=BBBB\n")) == 1
