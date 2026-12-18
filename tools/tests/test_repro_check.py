# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Unit tests for tools/repro_check.py (test plan U-REPRO-1..3)."""
import importlib.util
import io
import sys
import tarfile
from pathlib import Path

TOOLS = Path(__file__).resolve().parent.parent
spec = importlib.util.spec_from_file_location("repro_check", TOOLS / "repro_check.py")
rc = importlib.util.module_from_spec(spec)
sys.modules["repro_check"] = rc
spec.loader.exec_module(rc)


def _tar(files: dict[str, bytes], mtime: int, compression: str = "") -> bytes:
    buf = io.BytesIO()
    with tarfile.open(fileobj=buf, mode="w" + (":" + compression if compression else "")) as t:
        for name, data in files.items():
            ti = tarfile.TarInfo(name)
            ti.size, ti.mtime, ti.mode = len(data), mtime, 0o755 if name.endswith("bin/x") else 0o644
            t.addfile(ti, io.BytesIO(data))
    return buf.getvalue()


def gpkg(path: Path, image: dict[str, bytes], mtime: int = 1) -> Path:
    """Minimal GPKG: <pf>/gpkg-1, metadata.tar.xz (always different), image.tar.xz."""
    pf = path.name[: -len(".gpkg.tar")]
    members = {
        f"{pf}/gpkg-1": b"gpkg-1",
        f"{pf}/metadata.tar.xz": _tar({"metadata/BUILD_TIME": str(mtime).encode()}, mtime, "xz"),
        f"{pf}/image.tar.xz": _tar({f"image/{k}": v for k, v in image.items()}, mtime, "xz"),
    }
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(_tar(members, mtime))
    return path


def test_identical_images_despite_mtime_and_metadata(tmp_path):  # U-REPRO-1
    img = {"usr/bin/x": b"\x7fELF same", "usr/share/doc/x/README": b"doc"}
    a = gpkg(tmp_path / "a" / "zlib-1.4.gpkg.tar", img, mtime=1)
    b = gpkg(tmp_path / "b" / "zlib-1.4.gpkg.tar", img, mtime=2)
    r = rc.compare(a, b)
    assert r.identical and r.mtime_only == 2  # both files: same content, other mtime
    assert rc.main([str(a), str(b)]) == 0


def test_content_and_file_set_differences(tmp_path, capsys):  # U-REPRO-2
    a = gpkg(tmp_path / "a.gpkg.tar", {"usr/bin/x": b"one", "usr/lib/old.so": b"o"})
    b = gpkg(tmp_path / "b.gpkg.tar", {"usr/bin/x": b"two", "usr/lib/new.so": b"n"})
    r = rc.compare(a, b)
    assert r.differ == ["image/usr/bin/x"]
    assert r.only_a == ["image/usr/lib/old.so"] and r.only_b == ["image/usr/lib/new.so"]
    assert rc.main(["-v", str(a), str(b)]) == 1
    assert "~ image/usr/bin/x" in capsys.readouterr().out


def test_pkgdir_pairing_multi_instance(tmp_path, capsys):  # U-REPRO-3
    img = {"usr/bin/x": b"same"}
    gpkg(tmp_path / "A" / "sys-libs" / "zlib" / "zlib-1.4-1.gpkg.tar", img)
    gpkg(tmp_path / "B" / "sys-libs" / "zlib" / "zlib-1.4-2.gpkg.tar", img)
    gpkg(tmp_path / "A" / "app-arch" / "xz-utils" / "xz-utils-5.8.4-1.gpkg.tar", img)
    assert set(rc.index(tmp_path / "A")) == {"sys-libs/zlib-1.4", "app-arch/xz-utils-5.8.4"}
    assert rc.main([str(tmp_path / "A"), str(tmp_path / "B")]) == 2  # xz-utils unpaired
    out = capsys.readouterr().out
    assert "sys-libs/zlib-1.4: identical" in out
    assert "app-arch/xz-utils-5.8.4: present in one build only" in out
