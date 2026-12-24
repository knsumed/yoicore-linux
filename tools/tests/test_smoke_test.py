# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
import os
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from smoke_test import modules, run, verdict  # noqa: E402

SITE = "/usr/lib/python3.14/site-packages/"


def test_modules_nearest_to_site_packages():
    files = ["a/__init__.py", "a/b/__init__.py", "space/c/__init__.py", "space/d.py", "one.py", "tests/__init__.py",
             "_fast.cpython-314-x86_64-linux-gnu.so", "a-1.0.dist-info/METADATA", "__pycache__/one.cpython-314.pyc"]
    found = modules([SITE + f for f in files] + ["/usr/share/x/y.py"])
    assert found == ["_fast", "a", "one", "space.c", "space.d"]


def test_only_real_breakage_counts():
    assert verdict(1, "unknown option --version") is None
    assert verdict(0, "ImportError: optional, ignored") is None
    assert verdict(-11, "") == ("FAIL", "SIGSEGV")
    assert verdict(-6, "Can't create a GtkStyleContext without a display connection") is None
    assert verdict(134, "") == ("FAIL", "SIGABRT")
    assert verdict(1, "x\nModuleNotFoundError: No module named 'imp'\n")[0] == "FAIL"
    assert verdict(1, "Traceback (most recent call last):\nKeyError: 'HOME'")[0] == "warn"


def test_run():
    with tempfile.TemporaryDirectory() as folder:
        os.chmod(folder, 0o755)
        script = Path(folder) / "prog"
        script.write_text("#!/no/such/interpreter\n")
        script.chmod(0o755)
        assert verdict(*run([str(script)], 5, folder))[0] == "FAIL"
        assert run(["sleep", "9"], 1, folder)[0] == 0
