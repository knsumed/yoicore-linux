# SPDX-License-Identifier: GPL-2.0-only
import io
import shutil
from pathlib import Path

import pytest

from yoi import fallback

DATA = Path(__file__).parent / "data"


class FakeRunner:
    """Records argv lists; returns scripted exit codes; runs optional side effects."""

    def __init__(self, codes=None, effects=None):
        self.calls: list[list[str]] = []
        self.codes = list(codes or [])
        self.effects = list(effects or [])

    def run(self, argv):
        self.calls.append(list(argv))
        effect = self.effects.pop(0) if self.effects else None
        if effect:
            effect()
        return self.codes.pop(0) if self.codes else 0


@pytest.fixture
def eroot(tmp_path):
    """A fake EROOT with the yoiCore profile linked as make.profile."""
    profile = Path(__file__).resolve().parents[2] / "repo/yoicore/profiles/yoicore/amd64"
    portage_dir = tmp_path / "etc/portage"
    portage_dir.mkdir(parents=True)
    (portage_dir / "make.profile").symlink_to(profile)
    (tmp_path / "var/cache/edb").mkdir(parents=True)
    return tmp_path


@pytest.fixture
def out():
    return io.StringIO()


@pytest.fixture(autouse=True)
def no_portage(monkeypatch):
    """The CLI tests never query the Portage of the test machine."""
    def unavailable():
        raise ImportError("no portage")
    monkeypatch.setattr("yoi.binhost.Binhost", unavailable)


@pytest.fixture(autouse=True)
def emerge_log(tmp_path, monkeypatch):
    monkeypatch.setattr(fallback, "EMERGE_LOG", tmp_path / "emerge.log")


def put_mtimedb(eroot: Path, name: str = "mtimedb-failed.json", building: bool = True):
    """What emerge leaves when the first package of its list fails."""
    shutil.copy(DATA / name, eroot / "var/cache/edb/mtimedb")
    head = "sys-libs/ncurses-6.5_p20250809"
    with fallback.EMERGE_LOG.open("a") as f:
        f.write(f"1:  >>> emerge (1 of 2) {head} to /\n1:  === (1 of 2) Cleaning ({head}::/r)\n")
        if building:
            f.write(f"1:  === (1 of 2) Compiling/Packaging ({head}::/r)\n")
