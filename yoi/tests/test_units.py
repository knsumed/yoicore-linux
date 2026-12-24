# SPDX-License-Identifier: GPL-2.0-only
"""U-YOI-6 (CPU), U-YOI-7 (fallback helpers), U-YOI-10 (search), policy helpers."""

from pathlib import Path
from types import SimpleNamespace

import pytest

from conftest import DATA, put_mtimedb
from yoi import cpu, fallback, policy
from yoi.binhost import Binhost
from yoi.errors import YoiError
from yoi.search import Package, format_results, search


# --- CPU detection --------------------------------------------------------------

@pytest.mark.parametrize("sample,level", [
    ("ld-so-help-v3.txt", "x86-64-v3"),
    ("ld-so-help-v2.txt", "x86-64-v2"),
    ("ld-so-help-old.txt", "x86-64"),
    ("ld-so-help-recorded-glibc239.txt", "x86-64-v4"),
])
def test_psabi_level(sample, level):
    assert cpu.parse_psabi_level((DATA / sample).read_text()) == level


def test_detect_psabi_level_no_loader():
    assert cpu.detect_psabi_level(candidates=("/nonexistent/ld.so",)) == "x86-64"


def test_cpuid2cpuflags_parse():
    assert cpu.parse_cpuid2cpuflags("CPU_FLAGS_X86: aes avx sse4_2\n") == ["aes", "avx", "sse4_2"]
    assert cpu.parse_cpuid2cpuflags("garbage") == []


def test_render_make_conf_without_flags():
    conf = cpu.render_make_conf("x86-64-v2", [])
    assert "CPU_FLAGS_X86" not in conf and "-march=x86-64-v2" in conf


# --- fallback helpers ----------------------------------------------------------------

def test_resume_head(tmp_path):
    (tmp_path / "var/cache/edb").mkdir(parents=True)
    paths = fallback.Paths(tmp_path)
    assert fallback.resume_head(paths) is None
    put_mtimedb(tmp_path)
    head = "sys-libs/ncurses-6.5_p20250809"
    assert fallback.resume_head(paths) == head
    log = fallback.log_since(0)
    assert fallback.failed_build(paths, log) == head
    # built, then not installed: other compiler flags cannot help
    assert fallback.failed_build(paths, log + f"1:  === (1 of 2) Merging ({head}::/r)\n") is None


def test_absent_lists(tmp_path):
    host = tmp_path / "var/cache/edb/binhost/h.example/dl"
    repos = [SimpleNamespace(name=n, sync_uri=f"https://h.example/dl/{n}") for n in ("a", "b")]
    db = SimpleNamespace(_settings={"EROOT": str(tmp_path)})
    assert Binhost._absent_lists(db, repos) == []       # no list at all: no network
    (host / "a").mkdir(parents=True)
    (host / "a/Packages").touch()
    assert Binhost._absent_lists(db, repos) == ["b"]


def test_resume_head_corrupt(tmp_path):
    (tmp_path / "var/cache/edb").mkdir(parents=True)
    (tmp_path / "var/cache/edb/mtimedb").write_text("not json")
    assert fallback.resume_head(fallback.Paths(tmp_path)) is None


@pytest.mark.parametrize("cpv,cp", [("sys-libs/ncurses-6.5_p20250809", "sys-libs/ncurses"),
                                    ("dev-lang/python-3.14.10_p1", "dev-lang/python"),
                                    ("media-fonts/font-adobe-75dpi-1.0.4",
                                     "media-fonts/font-adobe-75dpi"),
                                    ("x11-libs/gtk+-3.24.41-r1", "x11-libs/gtk+")])
def test_cpv_to_cp(cpv, cp):
    assert fallback.cpv_to_cp(cpv) == cp


def test_steps_progress(tmp_path):
    paths = fallback.Paths(tmp_path)
    assert fallback.next_step(paths, "a/b") == 1
    fallback.write_step(paths, "a/b", 1)
    assert fallback.next_step(paths, "a/b") == 2
    fallback.write_step(paths, "a/b", 2)
    assert fallback.next_step(paths, "a/b") is None
    fallback.write_step(paths, "c/d", 1)
    assert fallback.read_steps(paths) == {"a/b": 2, "c/d": 1}


# --- policy ------------------------------------------------------------------------------

@pytest.mark.parametrize("atom,cp", [("sys-libs/glibc", "sys-libs/glibc"),
                                     (">=sys-libs/glibc-2.42-r1", "sys-libs/glibc"),
                                     ("=dev-lang/python-3.14*", "dev-lang/python"),
                                     ("sys-apps/portage:0/3[ipc]", "sys-apps/portage"),
                                     ("nano", "nano"),
                                     ("font-adobe-75dpi", "font-adobe-75dpi"),
                                     ("app-editors/nano::yoicore", "app-editors/nano")])
def test_atom_cp(atom, cp):
    assert policy.atom_cp(atom) == cp


def test_atom_cp_invalid():
    with pytest.raises(YoiError):
        policy.atom_cp("??")


def test_system_set_from_profile():
    profile = Path(__file__).resolve().parents[2] / "repo/yoicore/profiles/yoicore/amd64"
    system = policy.system_set(profile)
    assert {"sys-libs/glibc", "sys-apps/portage", "app-admin/yoi"} <= system
    assert "app-editors/nano" not in system


def test_system_set_parents_and_removal(tmp_path):
    base, child = tmp_path / "base", tmp_path / "child"
    base.mkdir()
    child.mkdir()
    (base / "packages").write_text("*a/one\n*a/two\n")
    (child / "parent").write_text("../base\n")
    (child / "packages").write_text("-*a/two\n*b/three\n")
    assert policy.system_set(child) == {"a/one", "b/three"}


# --- search ---------------------------------------------------------------------------------

class FakeIndex:
    def packages(self):
        return [Package("app-editors/nano", "9.3", "GNU GPL'd Pico clone", "9.3"),
                Package("app-editors/vim", "9.1", "Vim, an improved vi-style text editor", None),
                Package("dev-libs/nanomsg", None, "socket library", None)]


def test_search_names_and_descriptions():
    names = [p.cp for p in search(FakeIndex(), "editor")]
    assert names == ["app-editors/nano", "app-editors/vim"]


def test_search_exact_name_first():
    assert [p.cp for p in search(FakeIndex(), "nano")][0] == "app-editors/nano"


def test_search_names_only():
    assert [p.cp for p in search(FakeIndex(), "pico", descriptions=False)] == []


def test_format_results():
    text = format_results(search(FakeIndex(), "nano"))
    assert "app-editors/nano  [9.3]  (installed 9.3)" in text
    assert "dev-libs/nanomsg  [masked]  (not installed)" in text
    assert "2 package(s) found." in text
    assert format_results([]) == "No package found.\n"
