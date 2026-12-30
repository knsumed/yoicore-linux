# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""pipeline/publish-binhost.sh against a directory in place of GitHub (C75):
fake `gh` and `curl`, a throwaway key."""
import hashlib
import json
import os
import shutil
import subprocess
from pathlib import Path

import pytest

TOP = Path(__file__).resolve().parents[2]
SHARDS = ["packages", "packages-2", "packages-3"]
PRESET = ("/usr/libexec/gpg-preset-passphrase", "/usr/lib/gnupg/gpg-preset-passphrase",
          "/usr/lib/gnupg2/gpg-preset-passphrase", "/usr/bin/gpg-preset-passphrase")
pytestmark = pytest.mark.skipif(
    not (all(map(shutil.which, ("gpg", "gpgv", "jq"))) and any(map(os.path.exists, PRESET))),
    reason="needs gpg, gpgv, gpg-preset-passphrase and jq")

# $FAKE/<release>/<file>, and $FAKE/<release>.ids: {file: id}.
FAKE_GH = r'''#!/usr/bin/env python3
import hashlib, json, os, pathlib, re, shutil, subprocess, sys
assert not [k for k in os.environ if k.startswith(("YOI_SUBKEYS", "YOI_KEY"))], "the key is in the environment"
fake, a = pathlib.Path(os.environ["FAKE"]), sys.argv[1:]
with (fake / "log").open("a") as f:
    f.write(" ".join(x.rsplit("/", 1)[-1] if x.startswith("/") else x for x in a) + "\n")
def ids(rel, new=None):
    p = fake / f"{rel}.ids"
    if new is not None:
        p.write_text(json.dumps(new))
    return json.loads(p.read_text())
def by_id(n):
    for r in fake.glob("*.ids"):
        for f, i in ids(r.stem).items():
            if i == int(n):
                return r.stem, f
    sys.exit("gh: Not Found (HTTP 404)")
def out(data):
    if "--jq" in a:
        subprocess.run(["jq", "-r", a[a.index("--jq") + 1]], input=json.dumps(data), text=True, check=True)
    else:
        print(json.dumps(data))
if a[0] == "release":
    rel = a[2]
    if a[1] == "view":
        sys.exit(not (fake / rel).is_dir())
    if a[1] == "delete":
        shutil.rmtree(fake / rel)
        (fake / f"{rel}.ids").unlink()
        sys.exit()
    if a[1] == "create":
        (fake / rel).mkdir()
        ids(rel, {})
        sys.exit()
    have = ids(rel)
    if a[1] == "upload":
        for f in map(pathlib.Path, a[a.index("--clobber") + 1:]):
            shutil.copy(f, fake / rel / f.name)
            have[f.name] = int((fake / "next").read_text())
            (fake / "next").write_text(str(have[f.name] + 1))
    elif a[1] == "delete-asset":
        (fake / rel / a[3]).unlink()
        del have[a[3]]
    ids(rel, have)
    sys.exit()
url = next(x for x in a[1:] if x.startswith("repos/") or x == "rate_limit").split("?")[0]
if m := re.search(r"releases/tags/(.*)", url):
    if not (fake / m[1]).is_dir():
        sys.exit("HTTP 404")
    out({"id": m[1], "assets": [
        {"id": i, "name": f, "state": "uploaded",
         "digest": "sha256:" + hashlib.sha256((fake / m[1] / f).read_bytes()).hexdigest()} for f, i in ids(m[1]).items()]})
elif m := re.search(r"releases/assets/(\d+)", url):
    rel, f = by_id(m[1])
    have = ids(rel)
    if "Accept: application/octet-stream" in a:
        sys.stdout.buffer.write((fake / rel / f).read_bytes())
        sys.exit()
    n = have.pop(f)
    if "DELETE" in a:
        (fake / rel / f).unlink()
    else:
        name = a[a.index("-f") + 1].removeprefix("name=")
        assert name not in have
        (fake / rel / f).rename(fake / rel / name)
        have[name] = n
    ids(rel, have)
elif url == "rate_limit":
    out({"resources": {"core": {"remaining": 5000, "reset": 0}}})
elif url.endswith("/actions/runs/7"):
    out({"status": "in_progress"})
elif url.endswith("/actions/runs/7/jobs"):
    out({"jobs": [{"name": "build", "status": "completed"}, {"name": "publish-again", "status": "queued"}]})
else:
    sys.exit("unexpected: " + url)
'''
FAKE_CURL = r'''#!/usr/bin/env bash
out='' code=0
while (($#)); do
	case $1 in -o) out=$2; shift ;; -w) code=1; shift ;; https://*) url=$1 ;; esac
	shift
done
file=$FAKE/${url##*/releases/download/}
[[ ! -f ${file/github/stale} ]] || file=${file/github/stale}
if [[ -f $file ]]; then cp "$file" "$out"; ((!code)) || printf 200; exit 0; fi
if ((code)); then echo 'Not Found' > "$out"; printf 404; exit 0; fi
exit 22
'''


@pytest.fixture(scope="module")
def key(tmp_path_factory):
    # Not tmp_path: the socket of gpg-agent needs a short path.
    home = Path(subprocess.check_output(["mktemp", "-d"], text=True).strip())
    env = os.environ | {"GNUPGHOME": str(home)}

    def gpg(*args):
        return subprocess.run(["gpg", "--batch", "--quiet", "--pinentry-mode", "loopback", "--passphrase", "a secret", *args],
                              env=env, check=True, capture_output=True, text=True).stdout
    gpg("--quick-generate-key", "Throwaway test key", "ed25519", "cert", "never")
    fpr = next(ln.split(":")[9] for ln in gpg("--with-colons", "--list-keys").splitlines() if ln.startswith("fpr:"))
    for _ in range(3):
        gpg("--quick-add-key", fpr, "ed25519", "sign", "1y")
    yield {"public": gpg("--armor", "--export"), "secret": gpg("--armor", "--export-secret-subkeys")}
    subprocess.run(["gpgconf", "--kill", "all"], env=env)
    shutil.rmtree(home)


class Host:
    def __init__(self, tmp, key):
        self.tmp, self.key = tmp, key
        self.fake, self.tree, self.pkgdir = tmp / "github", tmp / "tree", tmp / "pkgdir"
        shutil.copytree(TOP / "pipeline", self.tree / "pipeline")
        shutil.copytree(TOP / "tools", self.tree / "tools")
        conf = self.tree / "config/client/etc/portage/binrepos.conf"
        conf.mkdir(parents=True)
        (conf / "yoicore.conf").write_text(
            "".join(f"[{s}]\nsync-uri = https://github.com/a/b/releases/download/{s}\n" for s in SHARDS))
        public = self.tree / "repo/yoicore/sec-keys/openpgp-keys-yoicore/files"
        public.mkdir(parents=True)
        (public / "test.asc").write_text(key["public"])
        gpg = subprocess.run(["gpg", "--dearmor"], input=key["public"].encode(), capture_output=True, check=True)
        (tmp / "public.gpg").write_bytes(gpg.stdout)
        for s in SHARDS:
            (self.fake / s).mkdir(parents=True)
            (self.fake / f"{s}.ids").write_text("{}")
        (self.fake / "next").write_text("1")
        (tmp / "bin").mkdir()
        for name, text in (("gh", FAKE_GH), ("curl", FAKE_CURL), ("sleep", "#!/bin/sh\n")):
            (tmp / "bin" / name).write_text(text)
            (tmp / "bin" / name).chmod(0o755)

        # The lock goes over git: a local repository in place of github.com.
        for args in (["init", "-q", "--bare", tmp / "git"], ["init", "-q", self.tree]):
            subprocess.run(["git", *args], check=True)
        subprocess.run(["git", "-c", "user.name=t", "-c", "user.email=t@t.invalid", "-C", self.tree, "commit", "-q", "--allow-empty", "-m", "x"], check=True)
        subprocess.run(["git", "-C", self.tree, "push", "-q", tmp / "git", "HEAD:refs/heads/main"], check=True)
        self.env = {"GIT_CONFIG_COUNT": "1", "GIT_CONFIG_VALUE_0": "https://github.com/a/b",
                    "GIT_CONFIG_KEY_0": f"url.{tmp}/git.insteadOf", "RELEASES_REPO": "a/b"}

    def lock(self, text=None):
        """The run named by the lock ("" without one); TEXT makes one."""
        git = ["git", "-C", self.tmp / "git"]
        if text:
            sha = subprocess.check_output([*git, "hash-object", "-w", "--stdin"], input=text, text=True).strip()
            subprocess.run([*git, "update-ref", "refs/tags/binhost-lock", sha], check=True)
        return subprocess.run([*git, "cat-file", "-p", "binhost-lock"], capture_output=True, text=True).stdout

    def publish(self, version, signed, data=""):
        """One package; returns what gh was asked."""
        shutil.rmtree(self.pkgdir, ignore_errors=True)
        (self.pkgdir / "a/x").mkdir(parents=True)
        (self.pkgdir / f"a/x/x-{version}-1.gpkg.tar").write_text(version + data)
        sha = hashlib.sha1((version + data).encode()).hexdigest()
        (self.pkgdir / "Packages").write_text(
            f"ARCH: amd64\nPACKAGES: 1\nTIMESTAMP: 5\n\nBUILD_TIME: {version}\nCPV: a/x-{version}\nSHA1: {sha}\nPATH: a/x/x-{version}-1.gpkg.tar\n\n")
        (self.fake / "log").write_text("")
        env = os.environ | self.env | {"PATH": f"{self.tmp}/bin:{os.environ['PATH']}", "FAKE": str(self.fake), "GH_TOKEN": "x",
                            "YOI_SUBKEYS": self.key["secret"] if signed else "",
                            "YOI_KEY_PASSPHRASE": "a secret" if signed else ""}
        r = subprocess.run([self.tree / "pipeline/publish-binhost.sh", self.pkgdir], env=env, capture_output=True, text=True)
        assert r.returncode == 0, r.stdout + r.stderr
        assert "failed:" not in r.stdout, r.stdout
        assert self.lock() == ""
        assert "PRIVATE KEY" not in r.stdout + r.stderr and "a secret" not in r.stdout + r.stderr
        assert not list(Path("/dev/shm").glob("yoi-sign.*"))
        for s in SHARDS:
            assert not list((self.fake / s).glob("*.new"))
            assert f"YOI_RELEASE: {s}\n" in (self.fake / s / "Packages").read_text()
        subprocess.run(["sha256sum", "--quiet", "--check"], check=True, cwd=self.fake, text=True,
                       input="".join(ln + "/Packages\n" for ln in self.sums().splitlines()))
        self.bundle()
        return (self.fake / "log").read_text()

    def bundle(self):
        """Packages.tar.zst holds what the releases have (C85)."""
        r = subprocess.run(["tar", "--zstd", "-xf", self.fake / "packages/Packages.tar.zst", "--to-command",
                            'echo "$TAR_FILENAME $(sha256sum | cut -c-64)"'], capture_output=True, text=True, check=True)
        assert sorted(r.stdout.split("\n")[:-1]) == sorted(
            f"{f.relative_to(self.fake)} {hashlib.sha256(f.read_bytes()).hexdigest()}"
            for s in SHARDS for f in (self.fake / s).glob("Packages*") if f.suffix in ("", ".asc"))

    def sums(self):
        return (self.fake / "packages/Packages.sums").read_text()

    def good(self, s):
        d = self.fake / s
        return (d / "Packages.asc").exists() and subprocess.run(
            ["gpgv", "--keyring", self.tmp / "public.gpg", d / "Packages.asc", d / "Packages"],
            capture_output=True).returncode == 0

    def time(self, s):
        return int(next(ln for ln in (self.fake / s / "Packages").read_text().split("\n") if ln.startswith("TIMESTAMP: "))[11:])


def test_signatures(tmp_path, key):
    h = Host(tmp_path, key)
    # No key: as before.  A release that does not exist yet is created.
    shutil.rmtree(h.fake / "packages-3")
    h.publish("1", signed=False)
    assert not list(h.fake.glob("*/*.asc"))
    first = h.time("packages")
    # The key comes: every index gets a signature, with a new index.
    h.publish("1", signed=True)
    assert all(map(h.good, SHARDS)) and h.time("packages") > first
    # Nothing new: nothing is replaced, with the key or without.
    for signed in (True, False):
        assert "upload" not in h.publish("1", signed)
    # One index changes.
    log = h.publish("2", signed=True)
    assert all(map(h.good, SHARDS)) and "upload packages-2" not in log
    assert [ln.split()[-1] for ln in log.splitlines() if " upload " in ln] == [
        "a__x__x-2-1.gpkg.tar", "Packages.sums", "Packages.asc.new", "Packages.sums"]
    assert "upload packages -R a/b --clobber Packages.tar.zst Packages.sums\n" in log
    # A publisher that died between the index and its signature.
    asc = h.fake / "packages-2/Packages.asc"
    asc.write_bytes((h.fake / "packages/Packages.asc").read_bytes())
    h.publish("2", signed=True)
    assert all(map(h.good, SHARDS))
    # The lock of a job that was killed, in a run that goes on.
    h.lock("7 build\n1 2\n")
    h.publish("2", signed=True)
    # A publisher from before C85 deletes the bundle: it comes back.
    (h.fake / "packages/Packages.tar.zst").unlink()
    have = json.loads((h.fake / "packages.ids").read_text())
    del have["Packages.tar.zst"]
    (h.fake / "packages.ids").write_text(json.dumps(have))
    h.publish("2", signed=True)
    # A file that no index lists (a publisher died before its index) goes away.
    (h.fake / "packages/a__lost-1-1.gpkg.tar").write_text("x")
    have = json.loads((h.fake / "packages.ids").read_text()) | {"a__lost-1-1.gpkg.tar": 999}
    (h.fake / "packages.ids").write_text(json.dumps(have))
    h.publish("2", signed=True)
    assert not (h.fake / "packages/a__lost-1-1.gpkg.tar").exists()
    # Without the key a changed index loses the signature of the old one.
    h.publish("3", signed=False)
    assert not (h.fake / "packages/Packages.asc").exists() and h.good("packages-2")
    assert json.loads((h.fake / "packages.ids").read_text()).keys() == {
        "Packages", "Packages.sums", "Packages.tar.zst", "a__x__x-3-1.gpkg.tar"}


def test_another_build_of_the_same_version(tmp_path, key):
    """The old file stays, under its name, until no index lists it."""
    h = Host(tmp_path, key)
    h.publish("1", signed=True)
    log = h.publish("1", signed=True, data=" again").splitlines()
    name = f"a__x__x-1-1.{hashlib.sha1(b'1 again').hexdigest()[:12]}.gpkg.tar"
    assert [f.name for f in (h.fake / "packages").glob("*.gpkg.tar")] == [name]
    upload, swap = (next(i for i, ln in enumerate(log) if " upload " in ln and what in ln) for what in (name, "Packages.asc.new"))
    assert upload < swap and not any("clobber a__x__x-1-1.gpkg.tar" in ln for ln in log)
    assert "upload" not in h.publish("1", signed=True, data=" again")


def test_a_release_that_loses_nearly_all_is_made_anew(tmp_path, key):
    h = Host(tmp_path, key)
    h.publish("1", signed=True)
    # 150 other packages, then a publisher that finds signed files of them all.
    names = [f"y{i}" for i in range(150)]

    def many(suffix):
        shutil.rmtree(h.pkgdir, ignore_errors=True)
        h.pkgdir.mkdir()
        text = f"ARCH: amd64\nPACKAGES: {len(names)}\nTIMESTAMP: 5\n\n"
        for n in names:
            (h.pkgdir / f"a__{n}-1-1{suffix}.gpkg.tar").write_text(n + suffix)
            text += f"BUILD_TIME: 7\nCPV: a/{n}-1\nPATH: a__{n}-1-1{suffix}.gpkg.tar\n\n"
        (h.pkgdir / "Packages").write_text(text)
        # Room for two of the new files beside the old ones, as in a full release.
        tool = h.tree / "tools/binhost_shards.py"
        tool.write_text((TOP / "tools/binhost_shards.py").read_text().replace("PEAK = 994", "PEAK = 153"))
        (h.fake / "log").write_text("")
        env = os.environ | h.env | {"PATH": f"{h.tmp}/bin:{os.environ['PATH']}", "FAKE": str(h.fake), "GH_TOKEN": "x",
                            "YOI_SUBKEYS": h.key["secret"], "YOI_KEY_PASSPHRASE": "a secret"}
        r = subprocess.run([h.tree / "pipeline/publish-binhost.sh", h.pkgdir], env=env, capture_output=True, text=True)
        assert r.returncode == 0, r.stdout + r.stderr
        return (h.fake / "log").read_text()

    assert "release delete" not in many("")
    log = many(".signed")
    assert log.count("release delete packages ") == 1
    listed = []
    for s in SHARDS:
        assert h.good(s)
        paths = [ln[6:] for ln in (h.fake / s / "Packages").read_text().split("\n") if ln.startswith("PATH: ")]
        assert {f.name for f in (h.fake / s).glob("*.gpkg.tar")} == set(paths)
        listed += paths
    assert sorted(listed) == sorted([f"a__{n}-1-1.signed.gpkg.tar" for n in names] + ["a__x__x-1-1.gpkg.tar"])
    subprocess.run(["sha256sum", "--quiet", "--check"], check=True, cwd=h.fake, text=True,
                   input="".join(ln + "/Packages\n" for ln in h.sums().splitlines()))
    h.bundle()


def test_an_old_index_from_the_cache(tmp_path, key):
    """The download address may still give the index before the last one."""
    h = Host(tmp_path, key)
    h.publish("1", signed=True)
    shutil.copytree(h.fake / "packages", tmp_path / "stale/packages")
    h.publish("2", signed=True)
    file = h.fake / "packages/a__x__x-2-1.gpkg.tar"
    assert "upload" not in h.publish("2", signed=True) and file.exists()


def test_a_listed_file_that_is_missing(tmp_path, key):
    h = Host(tmp_path, key)

    def lose():
        (h.fake / "packages/a__x__x-1-1.gpkg.tar").unlink()
        have = json.loads((h.fake / "packages.ids").read_text())
        del have["a__x__x-1-1.gpkg.tar"]
        (h.fake / "packages.ids").write_text(json.dumps(have))
    h.publish("1", signed=True)
    lose()
    h.publish("1", signed=True)
    assert (h.fake / "packages/a__x__x-1-1.gpkg.tar").exists() and h.good("packages")
    lose()
    h.publish("2", signed=True)
    assert "x-1-1" not in (h.fake / "packages/Packages").read_text()


def test_a_key_that_is_not_the_published_one(tmp_path, key):
    h = Host(tmp_path, key)
    h.publish("1", signed=False)
    before = (h.fake / "packages/Packages").read_text()
    files = h.tree / "repo/yoicore/sec-keys/openpgp-keys-yoicore/files/test.asc"
    files.write_text(next((TOP / "repo/yoicore/sec-keys/openpgp-keys-yoicore/files").glob("*.asc")).read_text())
    with pytest.raises(AssertionError, match="does not match the published key"):
        h.publish("2", signed=True)
    assert (h.fake / "packages/Packages").read_text() == before
