# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Tests for pipeline/gpkg_verify.py with GPKGs built and signed here
(a throwaway ed25519 key; needs gpg on the host)."""

import hashlib
import importlib.util
import io
import shutil
import subprocess
import tarfile
from pathlib import Path

import pytest

HERE = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("gpkg_verify", HERE.parent / "gpkg_verify.py")
gv = importlib.util.module_from_spec(spec)
spec.loader.exec_module(gv)

pytestmark = pytest.mark.skipif(shutil.which("gpg") is None, reason="gpg not installed")


def gpg(home, *args, data=None):
    return subprocess.run(["gpg", "--homedir", str(home), "--batch", "--passphrase", "",
                           "--pinentry-mode", "loopback", *args],
                          input=data, capture_output=True, check=True).stdout


@pytest.fixture(scope="module")
def keys(tmp_path_factory):
    """Two keys: the 'distribution' key and an unrelated one."""
    out = {}
    for name in ("dist", "other"):
        home = tmp_path_factory.mktemp(f"gnupg-{name}")
        home.chmod(0o700)
        gpg(home, "--quick-gen-key", f"{name} test key", "ed25519", "sign", "never")
        pub = home / "public.asc"
        pub.write_bytes(gpg(home, "--armor", "--export"))
        fpr = [l.split(":")[9] for l in gpg(home, "--with-colons", "--list-keys").decode().splitlines()
               if l.startswith("fpr:")][0]
        out[name] = (home, pub, fpr)
    return out


def make_gpkg(path, home, tamper=None, drop=None, unsigned_image=False):
    files = {"gpkg-1": b"", "metadata.tar.zst": b"metadata" * 50, "image.tar.zst": b"image" * 200}
    for n in ("metadata.tar.zst", "image.tar.zst"):
        if not (unsigned_image and n == "image.tar.zst"):
            files[n + ".sig"] = gpg(home, "--armor", "--detach-sign", data=files[n])
    lines = [f"DATA {n} {len(d)} BLAKE2B {hashlib.blake2b(d).hexdigest()} "
             f"SHA512 {hashlib.sha512(d).hexdigest()}" for n, d in files.items()]
    files["Manifest"] = gpg(home, "--clear-sign", data=("\n".join(lines) + "\n").encode())
    if tamper:
        name = tamper
        data = bytearray(files[name])
        data[0] ^= 0xFF
        files[name] = bytes(data)
    with tarfile.open(path, "w") as t:
        for n, d in files.items():
            if n == drop:
                continue
            ti = tarfile.TarInfo(f"pkg-1/{n}")
            ti.size = len(d)
            t.addfile(ti, io.BytesIO(d))
    return path


def run(paths, key, *extra):
    return gv.main([*map(str, paths), "--key", str(key), *extra])


def test_valid_package(tmp_path, keys, capsys):
    home, pub, fpr = keys["dist"]
    p = make_gpkg(tmp_path / "ok.gpkg.tar", home)
    assert run([p], pub, "--signer", fpr) == 0
    assert "1/1 packages valid" in capsys.readouterr().out


@pytest.mark.parametrize("kwargs,reason", [
    ({"tamper": "image.tar.zst"}, "BLAKE2B mismatch"),
    ({"tamper": "metadata.tar.zst"}, "BLAKE2B mismatch"),
    ({"drop": "Manifest"}, "no Manifest"),
    ({"drop": "image.tar.zst"}, "absent: image.tar.zst"),
    ({"unsigned_image": True}, "image.tar.zst: no detached signature"),
])
def test_invalid_packages(tmp_path, keys, capsys, kwargs, reason):
    home, pub, _ = keys["dist"]
    p = make_gpkg(tmp_path / "bad.gpkg.tar", home, **kwargs)
    assert run([p], pub) == 1
    assert reason in capsys.readouterr().out


def test_wrong_key(tmp_path, keys, capsys):
    p = make_gpkg(tmp_path / "ok.gpkg.tar", keys["dist"][0])
    assert run([p], keys["other"][1]) == 1
    assert "Manifest: bad or missing signature" in capsys.readouterr().out


def test_signer_restriction(tmp_path, keys, capsys):
    home, pub, _ = keys["dist"]
    p = make_gpkg(tmp_path / "ok.gpkg.tar", home)
    assert run([p], pub, "--signer", keys["other"][2]) == 1
    assert "not an accepted signer" in capsys.readouterr().out


def test_directory_scan(tmp_path, keys, capsys):
    home, pub, _ = keys["dist"]
    (tmp_path / "cat" / "a").mkdir(parents=True)
    make_gpkg(tmp_path / "cat" / "a" / "a-1.gpkg.tar", home)
    make_gpkg(tmp_path / "cat" / "a" / "a-2.gpkg.tar", home, tamper="image.tar.zst")
    assert run([tmp_path], pub) == 1
    assert "1/2 packages valid" in capsys.readouterr().out


def test_no_package(tmp_path, keys):
    assert run([tmp_path], keys["dist"][1]) == 2


def test_parse_manifest_rejects_garbage():
    with pytest.raises(gv.Invalid):
        gv.parse_manifest("NOTDATA x 1 BLAKE2B aa\n")
    with pytest.raises(gv.Invalid):
        gv.parse_manifest("DATA x 1 BLAKE2B aa\nDATA x 1 BLAKE2B aa\n")
