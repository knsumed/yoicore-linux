# SPDX-License-Identifier: GPL-2.0-only
"""Search against the real Portage API and ::yoicore (skipped without PORTAGE_SRC).

Run with:  PORTAGE_SRC=/path/to/portage-checkout pytest tests/test_portage_integration.py
"""

import os
import subprocess
import sys
from pathlib import Path

import pytest

TOP = Path(__file__).resolve().parents[2]
PORTAGE_SRC = os.environ.get("PORTAGE_SRC")

pytestmark = pytest.mark.skipif(not PORTAGE_SRC, reason="PORTAGE_SRC not set")

SCRIPT = r"""
import os, sys
sys.path.insert(0, os.environ["PORTAGE_SRC"] + "/lib")
sys.path.insert(0, os.environ["YOI_SRC"])
from yoi.search import PortageIndex, search, format_results
print(format_results(search(PortageIndex(), "nano")))
"""


def test_search_real_portage(tmp_path):
    cfg = tmp_path / "etc/portage"
    cfg.mkdir(parents=True)
    (cfg / "make.profile").symlink_to(TOP / "repo/yoicore/profiles/yoicore/amd64")
    env = dict(os.environ,
               PORTAGE_CONFIGROOT=str(tmp_path), ROOT=str(tmp_path), YOI_SRC=str(TOP / "yoi"),
               PORTAGE_REPOSITORIES=f"[DEFAULT]\nmain-repo = yoicore\n"
                                    f"[yoicore]\nlocation = {TOP}/repo/yoicore\n")
    proc = subprocess.run([sys.executable, "-c", SCRIPT], env=env,
                          capture_output=True, text=True, timeout=300)
    assert proc.returncode == 0, proc.stderr[-2000:]
    assert "app-editors/nano  [9.3]  (not installed)" in proc.stdout
