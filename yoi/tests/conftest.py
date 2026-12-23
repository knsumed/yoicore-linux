# SPDX-License-Identifier: GPL-2.0-only
import io
import shutil
from pathlib import Path

import pytest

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


def put_mtimedb(eroot: Path, name: str = "mtimedb-failed.json"):
    shutil.copy(DATA / name, eroot / "var/cache/edb/mtimedb")
