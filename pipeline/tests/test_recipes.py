# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""publish-recipes.sh and seed-recipes.sh on a small repository (C66, test plan U-PIPE-5)."""
import os
import shutil
import subprocess
from pathlib import Path

import pytest

PIPELINE = Path(__file__).resolve().parents[1]
# Stands in for Portage's egencache: one cache entry per ebuild, stale ones removed.
EGENCACHE = """#!/bin/bash
for a; do case $a in --repositories-configuration=*) cd "${a##*location = }";; esac; done
find metadata/md5-cache -type f > "${CACHE_SEEN}" 2>/dev/null
rm -rf metadata/md5-cache
for e in */*/*.ebuild; do
	mkdir -p "metadata/md5-cache/${e%%/*}"
	md5sum < "$e" > "metadata/md5-cache/${e%%/*}/$(basename "$e" .ebuild)"
done
"""


@pytest.mark.skipif(shutil.which("gpg") is None, reason="gpg not installed")
def test_publish_then_sync_a_seeded_copy(tmp_path):
    env = {**os.environ, "PATH": f"{tmp_path}/bin:{os.environ['PATH']}", "CACHE_SEEN": str(tmp_path / "seen"),
           "GIT_CONFIG_GLOBAL": "/dev/null", "GNUPGHOME": str(tmp_path / "gnupg")}
    env.pop("PORTAGE_SRC", None)
    env.pop("YOI_REPO_KEY", None)

    def run(*cmd, cwd=tmp_path):
        return subprocess.run(cmd, cwd=cwd, env=env, check=True, capture_output=True, text=True).stdout.strip()

    (tmp_path / "bin").mkdir()
    (tmp_path / "bin/egencache").write_text(EGENCACHE)
    (tmp_path / "bin/egencache").chmod(0o755)
    src, remote = tmp_path / "src", tmp_path / "remote.git"
    pkg = src / "repo/yoicore/app-misc/hello"
    pkg.mkdir(parents=True)
    (pkg / "hello-1.ebuild").write_text("EAPI=8\n")
    (src / "pipeline").mkdir()
    shutil.copy(PIPELINE / "publish-recipes.sh", src / "pipeline")
    run("git", "init", "-q", "--bare", str(remote))
    run("git", "init", "-q", cwd=src)

    def publish(message):
        run("git", "add", "-A", cwd=src)
        run("git", "-c", "user.name=t", "-c", "user.email=t@example.invalid", "commit", "-q", "--allow-empty",
            "-m", message, cwd=src)
        out = run("pipeline/publish-recipes.sh", f"file://{remote}", cwd=src)
        return out, run("git", "rev-parse", "recipes", cwd=remote)

    def files(commit="recipes", cwd=remote):
        return run("git", "ls-tree", "-r", "--name-only", commit, cwd=cwd).split()

    # The system as installed: a plain copy, then seeded.
    system = tmp_path / "system"
    shutil.copytree(src / "repo/yoicore", system)
    run(str(PIPELINE / "seed-recipes.sh"), str(system), f"file://{remote}")

    _, first = publish("one")
    assert files() == ["app-misc/hello/hello-1.ebuild", "metadata/md5-cache/app-misc/hello-1"]
    out, same = publish("nothing in repo/yoicore")
    assert "nothing changed" in out and same == first

    (pkg / "hello-1.ebuild").rename(pkg / "hello-2.ebuild")
    _, second = publish("two")
    assert files() == ["app-misc/hello/hello-2.ebuild", "metadata/md5-cache/app-misc/hello-2"]
    assert "app-misc/hello-1" in (tmp_path / "seen").read_text()  # the previous cache was reused
    assert run("git", "rev-list", "--count", "recipes", cwd=remote) == "1"
    assert run("git", "status", "--porcelain", cwd=src) == ""

    # What Portage's git sync runs on a checkout (lib/portage/sync/modules/git/git.py).
    upstream = run("git", "rev-parse", "--abbrev-ref", "--symbolic-full-name", "@{upstream}", cwd=system)
    assert upstream == "origin/recipes"
    run("git", "fetch", "origin", "--depth", "1", cwd=system)
    run("git", "clean", "--force", "-d", "-x", cwd=system)
    run("git", "reset", "--merge", f"refs/remotes/{upstream}", cwd=system)
    assert run("git", "rev-parse", "HEAD", cwd=system) == second
    assert sorted(str(p.relative_to(system)) for p in system.rglob("*") if p.is_file() and ".git" not in p.parts) == files()

    # A key that arrives after the recipes, or replaces another one, signs the same tree.
    (tmp_path / "gnupg").mkdir(mode=0o700)
    for name in ("old", "new"):
        run("gpg", "--batch", "--passphrase", "", "--quick-gen-key", f"{name} test key", "ed25519", "sign", "never")
        keys = run("gpg", "--batch", "--with-colons", "--list-keys", f"{name} test key")
        env["YOI_REPO_KEY"] = next(line.split(":")[9] for line in keys.splitlines() if line.startswith("fpr:"))
        out, signed = publish("same recipes, other key")
        assert "published" in out
        assert run("git", "log", "-1", "--format=%GF", "recipes", cwd=remote) == env["YOI_REPO_KEY"]
        assert "nothing changed" in publish("same recipes, same key")[0]
    env.pop("YOI_REPO_KEY")
    out, same = publish("no key: the signed commit stays")
    assert "nothing changed" in out and same == signed
    run("gpgconf", "--kill", "all")
