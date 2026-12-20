# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""tools/binhost_flat.py: flat binhost for a GitHub release (architecture C54)."""

import importlib.util
from pathlib import Path

import pytest

_spec = importlib.util.spec_from_file_location(
    "binhost_flat", Path(__file__).resolve().parent.parent / "binhost_flat.py")
bf = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(bf)

INDEX = """ARCH: amd64
URI: https://old.example/binpkgs
VERSION: 0

BUILD_ID: 1
CPV: x11-libs/gtk+-3.24.49
PATH: x11-libs/gtk+/gtk+-3.24.49-1.gpkg.tar
SIZE: 10

BUILD_ID: 1
CPV: dev-libs/foo-1.0
PATH: dev-libs/foo/foo-1.0-1.gpkg.tar
SIZE: 20
"""


def test_flat_names_are_github_safe():
    assert bf.flat_name("x11-libs/gtk+/gtk+-3.24.49-1.gpkg.tar") == \
        "x11-libs__gtk___gtk_-3.24.49-1.gpkg.tar"
    assert bf.flat_name("dev-libs/foo/foo-1.0-1.gpkg.tar").endswith(".gpkg.tar")


def test_flatten_rewrites_path_and_drops_uri():
    index, assets = bf.flatten(INDEX)
    assert "URI:" not in index
    assert "PATH: dev-libs__foo__foo-1.0-1.gpkg.tar" in index
    assert assets["dev-libs__foo__foo-1.0-1.gpkg.tar"] == "dev-libs/foo/foo-1.0-1.gpkg.tar"
    assert index.count("\n\n") == 3 and index.startswith("ARCH: amd64")


def test_missing_path_is_an_error():
    with pytest.raises(ValueError, match="no PATH for dev-libs/bar-1"):
        bf.flatten("ARCH: amd64\n\nCPV: dev-libs/bar-1\nSIZE: 1\n")


def test_main_links_every_binpkg(tmp_path):
    pkg = tmp_path / "pkgdir"
    for p in ("x11-libs/gtk+/gtk+-3.24.49-1.gpkg.tar", "dev-libs/foo/foo-1.0-1.gpkg.tar"):
        (pkg / p).parent.mkdir(parents=True, exist_ok=True)
        (pkg / p).write_text(p)
    (pkg / "Packages").write_text(INDEX)
    out = tmp_path / "out"
    assert bf.main(["x", str(pkg), str(out)]) == 0
    assert (out / "dev-libs__foo__foo-1.0-1.gpkg.tar").read_text() == "dev-libs/foo/foo-1.0-1.gpkg.tar"
    assert "PATH: x11-libs__gtk___gtk_-3.24.49-1.gpkg.tar" in (out / "Packages").read_text()
    (pkg / "dev-libs/foo/foo-1.0-1.gpkg.tar").unlink()
    assert bf.main(["x", str(pkg), str(tmp_path / "out2")]) == 1
