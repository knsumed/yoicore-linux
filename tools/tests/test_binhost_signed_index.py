# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
import hashlib
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import binhost_shards  # noqa: E402
import binhost_signed_index  # noqa: E402


def entry(name, data):
    return (f"BUILD_TIME: 5\nCPV: app-misc/{name}-1\nMD5: {hashlib.md5(data).hexdigest()}\n"
            f"PATH: app-misc__{name}-1-1.gpkg.tar\nSHA1: {hashlib.sha1(data).hexdigest()}\n"
            f"SIZE: {len(data)}\nSLOT: 0\n\n")


def test_only_changed_files_get_a_new_name_and_replace_the_old(tmp_path):
    old = "PACKAGES: 3\nVERSION: 0\n\n" + entry("a", b"old") + entry("b", b"same") + entry("gone", b"x")
    (tmp_path / "app-misc__a-1-1.gpkg.tar").write_bytes(b"signed!")
    (tmp_path / "app-misc__b-1-1.gpkg.tar").write_bytes(b"same")
    new, count = binhost_signed_index.signed_index(old, tmp_path)
    assert count == 1 and new.startswith("PACKAGES: 1\n")
    assert (tmp_path / "app-misc__a-1-1.signed.gpkg.tar").read_bytes() == b"signed!"
    assert "SIZE: 7\n" in new and hashlib.sha1(b"signed!").hexdigest() in new
    # Same BUILD_TIME: the signed file wins, and the unsigned one is deleted.
    index, uploads, deletes = binhost_shards.merge(new, {"p": old}, ["p"])
    assert uploads["p"] == ["app-misc__a-1-1.signed.gpkg.tar"]
    assert deletes["p"] == ["app-misc__a-1-1.gpkg.tar"]
    assert index["p"].count("CPV: ") == 3
