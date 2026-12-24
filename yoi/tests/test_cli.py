# SPDX-License-Identifier: GPL-2.0-only
"""U-YOI-2..5, U-YOI-7, U-YOI-9: behaviour of the CLI with a fake runner."""

import os
import signal
import subprocess
import sys
import time
from pathlib import Path

import pytest

from conftest import FakeRunner, put_mtimedb
from yoi import cli, errors, fallback


def run(argv, eroot, out, runner=None):
    runner = runner or FakeRunner()
    rc = cli.main(argv, runner=runner, paths=fallback.Paths(eroot), out=out)
    return rc, runner


# --- help and usage (U-YOI-9) ---------------------------------------------

@pytest.mark.parametrize("argv", [["--help"], ["install", "--help"], ["remove", "--help"],
                                  ["update", "--help"], ["search", "--help"],
                                  ["setup", "--help"]])
def test_help_exits_zero(argv, eroot, out, capsys):
    rc, _ = run(argv, eroot, out)
    assert rc == errors.OK
    assert "usage: yoi" in capsys.readouterr().out


def test_no_command_is_usage_error(eroot, out):
    assert run([], eroot, out)[0] == errors.USAGE


def test_unknown_option_is_usage_error(eroot, out):
    assert run(["install", "--bogus", "nano"], eroot, out)[0] == errors.USAGE


def test_version(eroot, out, capsys):
    assert run(["--version"], eroot, out)[0] == errors.OK
    assert "yoi-source 0.1.0" in capsys.readouterr().out


# --- install ------------------------------------------------------------------

def test_install_success(eroot, out):
    rc, r = run(["install", "--yes", "app-editors/nano"], eroot, out)
    assert rc == errors.OK
    assert r.calls == [["emerge", "--verbose", "--getbinpkg", "--usepkgonly",
                        "--binpkg-respect-use=y", "app-editors/nano"]]


def test_install_failure_without_build_is_exit_3(eroot, out):
    # e.g. resolution error or user answered "No": no resume list appears
    rc, r = run(["install", "nano"], eroot, out, FakeRunner(codes=[1]))
    assert rc == errors.EMERGE_FAILED and len(r.calls) == 1


class FakeBinhost:
    """What yoi.binhost would answer: zig has a recipe but no binary."""

    reachable = True
    absent_lists = []

    def missing(self, args):
        return (["dev-lang/zig"] if {"zig", ">=zig-1", "@langs"} & set(args) else [],
                [a for a in args if a == "typo"])

    def system(self):
        return ["sys-apps/sed"], ["sys-apps/new"]

    def kept_back(self):
        return ["app-editors/nano-9.3 (recipe: 9.4)"]


@pytest.fixture
def fake_binhost(monkeypatch):
    monkeypatch.setattr("yoi.binhost.Binhost", FakeBinhost)


@pytest.mark.parametrize("args,message", [
    (["nano", "zig"], "no binary package fits: dev-lang/zig"),
    (["nano", "zig"], "  sudo yoi install --source zig\n"),
    (["nano", ">=zig-1"], "  sudo yoi install --source '>=zig-1'\n"),
    (["@langs"], "  sudo yoi install --source @langs\n"),
    (["typo"], "no package named typo"),
    (["nano"], "If one is a download error"),
])
def test_install_without_binary_says_what_to_do(args, message, eroot, out, capsys, fake_binhost):
    rc, r = run(["install", *args], eroot, out, FakeRunner(codes=[1]))
    assert rc == errors.EMERGE_FAILED and len(r.calls) == 1
    assert message in capsys.readouterr().err


def test_install_without_network(eroot, out, capsys, fake_binhost, monkeypatch):
    monkeypatch.setattr(FakeBinhost, "reachable", False)
    assert run(["install", "zig"], eroot, out, FakeRunner(codes=[1]))[0] == errors.EMERGE_FAILED
    assert "check the network" in capsys.readouterr().err


def test_install_with_a_part_of_the_list(eroot, out, capsys, fake_binhost, monkeypatch):
    monkeypatch.setattr(FakeBinhost, "absent_lists", ["yoicore-10"])
    assert run(["install", "zig"], eroot, out, FakeRunner(codes=[1]))[0] == errors.EMERGE_FAILED
    assert "(yoicore-10):\ntry again in a few minutes" in capsys.readouterr().err


def test_install_empty_name_is_usage_error(eroot, out):
    rc, r = run(["install", ""], eroot, out)
    assert rc == errors.USAGE and r.calls == []


def test_install_answer_no_is_not_explained(eroot, out, capsys, fake_binhost):
    assert run(["install", "zig"], eroot, out, FakeRunner(codes=[130]))[0] == errors.EMERGE_FAILED
    assert "no binary" not in capsys.readouterr().err


def test_source_installs_the_compiler_first(eroot, out):
    _, r = run(["install", "--yes", "--source", "nano"], eroot, out)
    assert r.calls[0][-2:] == ["llvm-core/clang", "llvm-core/lld"] and len(r.calls) == 2
    for name in ("clang-22.1.8", "lld-22.1.8-r1"):
        (eroot / "var/db/pkg/llvm-core" / name).mkdir(parents=True)
    assert len(run(["install", "--yes", "--source", "nano"], eroot, out)[1].calls) == 1


def test_changes_need_root(eroot, out, capsys, monkeypatch):
    monkeypatch.setattr("os.geteuid", lambda: 1000)
    monkeypatch.setattr("subprocess.Popen", lambda argv: pytest.fail("ran emerge"))
    for argv in (["install", "nano"], ["remove", "nano"], ["update"], ["setup"]):
        assert cli.main(argv, paths=fallback.Paths(eroot), out=out) == errors.USAGE
        assert "sudo yoi" in capsys.readouterr().err


def test_dry_run_runs_nothing(eroot, out):
    rc = cli.main(["install", "--dry-run", "nano"], paths=fallback.Paths(eroot), out=out)
    assert rc == errors.OK
    assert out.getvalue().startswith("would run: emerge --verbose --ask --getbinpkg")


# --- fallback ladder (U-YOI-7) ---------------------------------------------------

def test_fallback_step1_then_success(eroot, out):
    runner = FakeRunner(codes=[1, 0], effects=[lambda: put_mtimedb(eroot)])
    rc, r = run(["install", "--yes", "app-editors/nano"], eroot, out, runner)
    assert rc == errors.OK
    assert r.calls[1] == ["emerge", "--resume", "--verbose"]
    env = (eroot / "etc/portage/package.env/yoi-fallback").read_text()
    assert "sys-libs/ncurses yoi-fallback-1.conf" in env
    conf = (eroot / "etc/portage/env/yoi-fallback-1.conf").read_text()
    assert '-march=x86-64 ' in conf
    assert "fallback step 1" in out.getvalue()


def test_fallback_ladder_exhausted_is_exit_4(eroot, out):
    # The list is the same each time, even before the first run (a Ctrl-C).
    put_mtimedb(eroot)
    runner = FakeRunner(codes=[1, 1, 1], effects=[lambda: put_mtimedb(eroot)] * 3)
    rc, r = run(["install", "--yes", "nano"], eroot, out, runner)
    assert rc == errors.FALLBACK_EXHAUSTED
    assert len(r.calls) == 3          # initial + resume step 1 + resume step 2
    env = (eroot / "etc/portage/package.env/yoi-fallback").read_text()
    assert "sys-libs/ncurses yoi-fallback-2.conf" in env
    assert 'CC="gcc"' in (eroot / "etc/portage/env/yoi-fallback-2.conf").read_text()


def test_stale_resume_list_is_not_a_new_failure(eroot, out):
    put_mtimedb(eroot)                 # stale resume list from an earlier run
    rc, r = run(["install", "--yes", "nano"], eroot, out, FakeRunner(codes=[1]))
    assert rc == errors.EMERGE_FAILED and len(r.calls) == 1
    assert not (eroot / "etc/portage/package.env/yoi-fallback").exists()


@pytest.mark.parametrize("rc,binary", [(130, False), (-15, False), (1, True)])
def test_no_fallback_after_ctrl_c_or_for_a_binary(rc, binary, eroot, out):
    def effect():
        put_mtimedb(eroot)
        p = eroot / "var/cache/edb/mtimedb"
        if binary:
            p.write_text(p.read_text().replace('"ebuild"', '"binary"'))
    code, r = run(["install", "--yes", "nano"], eroot, out, FakeRunner([rc], [effect]))
    assert code == errors.EMERGE_FAILED and len(r.calls) == 1
    assert not (eroot / "etc/portage/package.env/yoi-fallback").exists()


def test_no_fallback_after_a_failed_download(eroot, out, capsys):
    runner = FakeRunner([1], [lambda: put_mtimedb(eroot, building=False)])
    code, r = run(["update", "--yes", "--no-sync"], eroot, out, runner)
    assert code == errors.EMERGE_FAILED and len(r.calls) == 1
    assert "could not be downloaded" in capsys.readouterr().err
    assert not (eroot / "etc/portage/package.env/yoi-fallback").exists()


def test_no_fallback_in_pretend(eroot, out):
    runner = FakeRunner(codes=[1], effects=[lambda: put_mtimedb(eroot)])
    rc, r = run(["install", "--pretend", "nano"], eroot, out, runner)
    assert rc == errors.EMERGE_FAILED and len(r.calls) == 1


# --- remove (U-YOI-3) ----------------------------------------------------------

@pytest.mark.parametrize("atom", ["sys-libs/glibc", "glibc", ">=sys-libs/glibc-2.42",
                                  "sys-apps/portage:0", "app-admin/yoi", "@system"])
def test_remove_system_refused_without_calling_emerge(atom, eroot, out):
    rc, r = run(["remove", "--yes", atom], eroot, out)
    assert rc == errors.POLICY and r.calls == []


def test_remove_regular_package(eroot, out):
    rc, r = run(["remove", "--yes", "app-editors/nano"], eroot, out)
    assert rc == errors.OK
    assert r.calls == [["emerge", "--depclean", "--with-bdeps=n", "--verbose", "app-editors/nano"]]


def test_remove_failure_is_exit_3(eroot, out):
    assert run(["remove", "--yes", "nano"], eroot, out, FakeRunner(codes=[1]))[0] == \
        errors.EMERGE_FAILED


# --- update (U-YOI-4) ------------------------------------------------------------

def test_update_runs_all_steps(eroot, out):
    rc, r = run(["update", "--yes"], eroot, out)
    assert rc == errors.OK
    assert [c[0:2] for c in r.calls] == [["emaint", "sync"], ["emerge", "--update"],
                                        ["emerge", "--verbose"], ["emerge", "--depclean"]]


def test_update_sync_failure_is_exit_5_and_stops(eroot, out):
    rc, r = run(["update", "--yes"], eroot, out, FakeRunner(codes=[1]))
    assert rc == errors.SYNC_FAILED and len(r.calls) == 1


def test_update_world_failure_stops(eroot, out):
    rc, r = run(["update", "--yes", "--no-sync"], eroot, out, FakeRunner(codes=[1]))
    assert rc == errors.EMERGE_FAILED and len(r.calls) == 1


def test_update_depclean_failure(eroot, out):
    rc, r = run(["update", "--yes", "--no-sync"], eroot, out, FakeRunner(codes=[0, 0, 1]))
    assert rc == errors.EMERGE_FAILED and len(r.calls) == 3


def test_update_cleanup_refused_is_success(eroot, out):
    rc, _ = run(["update", "--no-sync"], eroot, out, FakeRunner(codes=[0, 0, 130]))
    assert rc == errors.OK


def test_update_leaves_out_a_system_package_without_binary(eroot, out, fake_binhost):
    rc, r = run(["update", "--yes", "--no-sync"], eroot, out, FakeRunner(codes=[1]))
    assert rc == errors.OK and len(r.calls) == 4
    assert r.calls[1][-3:] == ["--oneshot", "@selected", "sys-apps/sed"]
    assert "no binary package fits: sys-apps/new" in out.getvalue()
    assert "kept: app-editors/nano-9.3 (recipe: 9.4)" in out.getvalue()


def test_update_old_libraries_without_new_binary(eroot, out):
    rc, r = run(["update", "--yes", "--no-sync"], eroot, out, FakeRunner(codes=[0, 1]))
    assert rc == errors.OK and len(r.calls) == 3


def test_update_pretend_no_sync(eroot, out):
    rc, r = run(["update", "--pretend"], eroot, out)
    assert rc == errors.OK and r.calls[0][0] == "emerge"


# --- setup ----------------------------------------------------------------------------

def test_setup_writes_make_conf_dir(eroot, out, monkeypatch):
    monkeypatch.setattr("yoi.cpu.detect_psabi_level", lambda: "x86-64-v3")
    monkeypatch.setattr("yoi.cpu.detect_cpu_flags", lambda: ["avx", "avx2"])
    assert run(["setup"], eroot, out)[0] == errors.OK
    conf = (eroot / "etc/portage/make.conf/50-yoi-cpu.conf").read_text()
    assert 'CFLAGS="-march=x86-64-v3 -mtune=generic -O2 -pipe"' in conf
    assert 'CPU_FLAGS_X86="avx avx2"' in conf


def test_setup_refuses_make_conf_file(eroot, out, monkeypatch):
    monkeypatch.setattr("yoi.cpu.detect_psabi_level", lambda: "x86-64-v2")
    monkeypatch.setattr("yoi.cpu.detect_cpu_flags", lambda: [])
    (eroot / "etc/portage/make.conf").write_text("# file\n")
    assert run(["setup"], eroot, out)[0] == errors.USAGE


def test_setup_pretend_writes_nothing(eroot, out, monkeypatch):
    monkeypatch.setattr("yoi.cpu.detect_psabi_level", lambda: "x86-64-v2")
    monkeypatch.setattr("yoi.cpu.detect_cpu_flags", lambda: [])
    assert run(["setup", "--pretend"], eroot, out)[0] == errors.OK
    assert not (eroot / "etc/portage/make.conf").exists()
    assert "would write" in out.getvalue()


# --- search (U-YOI-10) -------------------------------------------------------------------

def test_search_with_index(eroot, out):
    from test_units import FakeIndex
    ctx = cli.Context(runner=FakeRunner(), opts=cli.commands.Options(),
                      paths=fallback.Paths(eroot), out=out)
    assert cli.cmd_search(ctx, "nano", names_only=False, index=FakeIndex()) == errors.OK
    assert "app-editors/nano" in out.getvalue()


def test_search_without_portage_falls_back_to_emerge(eroot, out, monkeypatch):
    def no_portage():
        raise ImportError("no portage")
    monkeypatch.setattr("yoi.search.PortageIndex", no_portage)
    rc, r = run(["search", "nano"], eroot, out)
    assert rc == errors.OK and r.calls == [["emerge", "--search", "nano"]]


def test_main_without_runner_uses_subprocess(eroot, out, monkeypatch):
    seen = []
    monkeypatch.setattr("os.geteuid", lambda: 0)
    monkeypatch.setattr("yoi.runner.SubprocessRunner.run",
                        lambda self, argv: seen.append(argv) or 0)
    rc = cli.main(["remove", "--yes", "app-editors/nano"], paths=fallback.Paths(eroot), out=out)
    assert rc == errors.OK and seen == [
        ["emerge", "--depclean", "--with-bdeps=n", "--verbose", "app-editors/nano"]]


def test_missing_emerge_binary(monkeypatch):
    from yoi.runner import SubprocessRunner
    monkeypatch.setenv("PATH", "/nonexistent")
    assert SubprocessRunner().run(["emerge"]) == 127


def test_ctrl_c_waits_for_emerge(tmp_path):
    """The child gets SIGINT itself and cleans up; yoi must not kill it."""
    script = ("trap 'sleep 1; touch cleaned; exit 1' INT; "
              "touch ready; while :; do sleep 0.1; done")
    code = ("from yoi.runner import SubprocessRunner; import sys; "
            "sys.exit(SubprocessRunner().run(['bash', '-c', sys.argv[1]]))")
    proc = subprocess.Popen([sys.executable, "-c", code, script], cwd=tmp_path,
                            env={**os.environ, "PYTHONPATH": str(Path(cli.__file__).parents[1])},
                            start_new_session=True)
    while not (tmp_path / "ready").exists():
        time.sleep(0.05)
    os.killpg(proc.pid, signal.SIGINT)
    assert proc.wait(timeout=10) == 130
    assert (tmp_path / "cleaned").exists()
