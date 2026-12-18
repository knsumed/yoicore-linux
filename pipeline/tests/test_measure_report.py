# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Unit tests for pipeline/measure_report.py (test plan U-PIPE-1..4)."""
import importlib.util
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("measure_report", HERE.parent / "measure_report.py")
mr = importlib.util.module_from_spec(spec)
sys.modules["measure_report"] = mr
spec.loader.exec_module(mr)
DATA = HERE / "data"


def test_parse_emerge_log_ok_and_failed():  # U-PIPE-1
    merges = mr.parse_emerge_log((DATA / "emerge.log").read_text())
    assert [(m.cpv, m.status, m.seconds) for m in merges] == [
        ("sys-libs/zlib-1.4", "ok", 45),
        ("app-arch/xz-utils-5.8.4", "ok", 90),
        ("dev-lang/perl-5.44.0", "failed", None),
    ]


def test_window_filters_other_runs():
    merges = mr.parse_emerge_log((DATA / "emerge.log").read_text(), since=1700000058)
    assert [m.cpv for m in merges] == ["app-arch/xz-utils-5.8.4", "dev-lang/perl-5.44.0"]


def test_peak_relative_to_sample_before_start():  # U-PIPE-2
    s = mr.read_samples(DATA / "samples.csv")
    assert mr.peak_kib(s, 1700000010, 1700000055) == 30000
    assert mr.peak_kib(s, 1700000060, 1700000150) == 240000   # 1250000 - 1010000
    assert mr.peak_kib(s, 1700000160, None) == 650000          # failed: until last sample; base 1250000
    assert mr.peak_kib([], 1, 2) is None


def test_sizes_from_vdb_and_pkgdir(tmp_path):  # U-PIPE-3
    vdb = tmp_path / "vdb" / "sys-libs" / "zlib-1.4"
    vdb.mkdir(parents=True)
    (vdb / "SIZE").write_text("524288\n")
    pk = tmp_path / "pkg" / "sys-libs" / "zlib"
    pk.mkdir(parents=True)
    (pk / "zlib-1.4-1.gpkg.tar").write_bytes(b"x" * 1000)
    assert mr.installed_bytes(tmp_path / "vdb", "sys-libs/zlib-1.4") == 524288
    assert mr.binpkg_bytes(tmp_path / "pkg", "sys-libs/zlib-1.4") == 1000
    assert mr.binpkg_bytes(tmp_path / "pkg", "sys-libs/zlib-1.5") is None


def test_main_writes_csv_and_markdown(tmp_path):  # U-PIPE-4
    rc = mr.main(["--emerge-log", str(DATA / "emerge.log"), "--samples", str(DATA / "samples.csv"),
                  "--vdb", str(tmp_path), "--pkgdir", str(tmp_path),
                  "--csv", str(tmp_path / "r.csv"), "--markdown", str(tmp_path / "r.md")])
    assert rc == 1  # one failed package
    md = (tmp_path / "r.md").read_text()
    assert "| sys-libs/zlib-1.4 | ok | 45 s | 31 MB |" in md
    assert "| dev-lang/perl-5.44.0 | failed | — |" in md
    assert "**Total / max** | | **2 min 15 s** | **666 MB**" in md
    assert (tmp_path / "r.csv").read_text().splitlines()[0] == "cpv,status,seconds,peak_mb,inst_mb,pkg_mb"


def test_formatting():
    assert mr.fmt_time(59) == "59 s"
    assert mr.fmt_time(3600 * 2 + 300) == "2 h 05 min"
    assert mr.fmt_mb(None) == "—"
    assert mr.fmt_mb(2.5e9) == "2.5 GB"
