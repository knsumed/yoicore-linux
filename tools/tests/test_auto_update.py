# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Unit tests for tools/auto_update.py."""

import argparse
import datetime
import json
import subprocess
import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

import auto_update as au  # noqa: E402
import binhost_links  # noqa: E402


def block(cpv, **fields):
    return "\n".join([f"CPV: {cpv}", *(f"{k}: {v}" for k, v in fields.items())])


def group(*atoms, again=(), members=None, imported=()):
    return {"atoms": [f"={a}" for a in atoms], "again": [f"={a}" for a in again], "imported": list(imported),
            "members": members or [[au.cp_of(a), "0", a.removeprefix(au.cp_of(a) + "-")] for a in atoms]}


def test_reads_the_watch_report():
    report = ("# Watch\n\n## Urgent (2)\n\n- net-misc/curl 8.1: 8.2\n- dev-libs/a 1: security advisory [x](y), z\n"
              "\n## Newer version upstream (1)\n\n- app-misc/b 1.0-r1: 1.1\n"
              "\n## Newer, still testing in Gentoo (1)\n\n- app-misc/c 1: 2\n")
    assert au.wanted(report) == [("net-misc/curl", "8.1", "8.2"), ("app-misc/b", "1.0-r1", "1.1")]


def test_some_packages_are_left_to_a_human():
    rules = "# comment\nsys-libs/glibc 2.43*\nllvm-core/* # toolchain\n"
    assert not au.by_hand("sys-libs/glibc", "2.43-r10", rules)
    assert au.by_hand("sys-libs/glibc", "2.44", rules)
    assert au.by_hand("llvm-core/clang", "22.1.9", rules)
    assert not au.by_hand("app-misc/b", "1", rules)


def test_the_list_by_hand_has_the_toolchain():
    rules = au.BY_HAND.read_text()
    assert all(au.by_hand(cp, "999", rules) for cp in (
        "sys-libs/glibc", "llvm-core/llvm", "dev-lang/rust-bin", "dev-qt/qtbase", "dev-libs/openssl", "gui-wm/advina"))
    assert not any(au.by_hand(cp, "999", rules) for cp in ("www-client/firefox-bin", "sys-kernel/vanilla-kernel", "net-misc/curl"))


def test_a_kde_release_and_the_kernel_go_together():
    groups = au.grouped([("kde-plasma/kwin", "6.1", "6.2"), ("virtual/dist-kernel", "6.18.1", "6.18.1_p1"),
                         ("app-misc/b", "6.1", "6.2"), ("kde-plasma/libplasma", "6.1-r2", "6.2"),
                         ("sys-kernel/vanilla-kernel", "6.18.1-r1", "6.18.2")])
    assert [[m[0] for m in g] for g in groups] == [
        ["kde-plasma/kwin", "kde-plasma/libplasma"], ["app-misc/b"], ["sys-kernel/vanilla-kernel", "virtual/dist-kernel"]]
    assert groups[2][1] == ("virtual/dist-kernel", "6.18.1", "6.18.2")


def test_a_new_subslot_builds_its_users_again():
    published = binhost_links.parse("\n\n".join([
        block("a/user-1", RDEPEND=">=dev-libs/x-1:0/5= dev-libs/y:="), block("a/other-1", RDEPEND="dev-libs/x:1/5="),
        block("a/free-1", RDEPEND="dev-libs/x"), block("a/build-1", DEPEND="dev-libs/x:0/5=[ssl]")]))
    assert au.rebuilds({"dev-libs/x": ("0", "6")}, published) == ["a/build-1", "a/user-1"]
    assert au.rebuilds({"dev-libs/x": ("0", "5")}, published) == []


def test_jobs_have_what_their_packages_are_built_for():
    users = [f"a/u{n}-1" for n in range(40)]
    jobs = au.split([group("a/b-1"), group("dev-libs/x-2", again=users)], 4)
    assert len(jobs) == 4 and sum("=a/b-1" in j for j in jobs) == 1
    assert all("=dev-libs/x-2" in j for j in jobs)
    assert sorted(a for j in jobs for a in j if a.startswith("=a/u")) == sorted(f"={u}" for u in users)
    assert au.split([], 4) == []


def problems(text):
    return set(binhost_links.undeclared(text, set()))


def test_gate():
    published = "\n\n".join(["ARCH: amd64", block("dev-libs/x-1", SLOT="0", PROVIDES="x86_64: libx.so.1", BUILD_TIME="1"),
                             block("a/user-1-r1", SLOT="0", RDEPEND="dev-libs/x", REQUIRES="x86_64: libx.so.1", BUILD_TIME="1")])
    x2 = block("dev-libs/x-2", SLOT="0", PROVIDES="x86_64: libx.so.2", BUILD_TIME="2")
    user = block("a/user-1-r2", SLOT="0", RDEPEND="dev-libs/x", REQUIRES="x86_64: libx.so.2", BUILD_TIME="2")
    fine = block("a/fine-2", SLOT="0", BUILD_TIME="2")
    lonely, free, lost = group("dev-libs/x-2"), group("a/fine-2"), group("a/lost-1")
    # The library alone would break its user; the next attempt builds that one again too.
    good, why = au.check([lonely, free, lost], {"dev-libs/x-2": x2, "a/fine-2": fine}, published, problems)
    assert good == [free] and why == {0: "rebuild a/user-1-r1", 2: "not built: a/lost-1"}
    both = group("dev-libs/x-2", again=["a/user-1-r2"])
    assert au.check([both], {"dev-libs/x-2": x2, "a/user-1-r2": user}, published, problems) == ([both], {})
    # An update that itself lacks a library.
    bad = block("a/fine-2", SLOT="0", REQUIRES="x86_64: libnone.so.3", BUILD_TIME="2")
    assert au.check([free], {"a/fine-2": bad}, published, problems) == ([], {0: "a/fine lacks libnone.so.3"})


def test_gate_finds_an_update_that_no_longer_brings_a_library():
    published = "\n\n".join(["ARCH: amd64", block("l/z-1", SLOT="0", PROVIDES="x86_64: libz.so.1"),
                             block("l/x-1", SLOT="0", RDEPEND="l/z", PROVIDES="x86_64: libx.so.1"),
                             block("a/user-1", SLOT="0", RDEPEND="l/x", REQUIRES="x86_64: libx.so.1 libz.so.1")])
    built = {"l/x-2": block("l/x-2", SLOT="0", PROVIDES="x86_64: libx.so.1", BUILD_TIME="2"), "a/fine-2": block("a/fine-2", BUILD_TIME="2")}
    fine = group("a/fine-2")
    assert au.check([group("l/x-2"), fine], built, published, problems) == ([fine], {0: "rebuild a/user-1"})


def test_gate_names_every_slot_to_build_again():
    user = {"REQUIRES": "x86_64: libx.so.1", "RDEPEND": "l/x"}
    published = "\n\n".join(["ARCH: amd64", block("l/x-1", PROVIDES="x86_64: libx.so.1"),
                             block("a/u-1.5", SLOT="1", **user), block("a/u-2.5", SLOT="2", **user)])
    assert au.check([group("l/x-2")], {"l/x-2": block("l/x-2", BUILD_TIME="2")}, published, problems)[1] == {0: "rebuild a/u-1.5 a/u-2.5"}


def test_a_machine_that_did_not_finish_is_no_verdict(tmp_path, monkeypatch):
    monkeypatch.setattr(au, "findings", lambda text, system: set())
    (tmp_path / "plan.json").write_text(json.dumps({"groups": [group("a/one-2")], "jobs": [["=a/one-2"]]}))
    (tmp_path / "published").write_text("ARCH: amd64\n\n")

    def verdict(name, state):
        au.write(tmp_path / name, "PACKAGES: 0", {})
        (tmp_path / name / "state").write_text(f"{state}\n")
        au.gate(argparse.Namespace(plan=tmp_path, published=tmp_path / "published", out=tmp_path / "out", built=[tmp_path / name]))
        return json.loads((tmp_path / "out/gate.json").read_text())["failed"][0][2]
    assert verdict("built-1-0", "continue") == au.NO_FAULT
    assert verdict("built-1-0", "done") == verdict("built-2-0", "continue") == "not built: a/one-2"


@pytest.fixture
def main_branch(tmp_path, monkeypatch):
    repo = tmp_path / "top/repo/yoicore"
    for cp in ("a/one", "a/two", "a/three"):
        (repo / cp).mkdir(parents=True)
        (repo / cp / f"{cp[2:]}-1.ebuild").write_text("old\n")
    for d in ("eclass", "licenses", "profiles"):
        (repo / d).mkdir()
        (repo / d / "categories").write_text("a\n")
    (repo / "IMPORTS").write_text("# top\na/one-1\tgentoo@1\td\na/two-1\tgentoo@1\td\na/three-1\tgentoo@1\td\n")
    top = tmp_path / "top"
    (top / "maintenance").mkdir()

    def git(*a):
        return subprocess.run(["git", "-C", str(top), "-c", "user.name=t", "-c", "user.email=t@t.invalid", *a],
                              check=True, capture_output=True, text=True).stdout
    git("init", "-q")
    git("add", "-A")
    git("commit", "-qm", "base")
    for name, value in (("TOP", top), ("REPO", repo), ("HELD", top / "maintenance/held.tsv")):
        monkeypatch.setattr(au, name, value)
    return top, repo, git


def test_finish_takes_what_passed_and_notes_the_rest(main_branch, tmp_path, capsys):
    top, repo, git = main_branch
    base = git("rev-parse", "HEAD").strip()
    plan, candidate = tmp_path / "plan", tmp_path / "candidate"
    plan.mkdir()
    for n in ("one", "two", "three"):
        (repo / f"a/{n}/{n}-1.ebuild").rename(repo / f"a/{n}/{n}-2.ebuild")
    (repo / "IMPORTS").write_text("# top\na/one-2\tgentoo@2\te\na/two-2\tgentoo@2\te\na/three-2\tgentoo@2\te\n")
    git("add", "-A")
    (plan / "changes.patch").write_text(git("diff", "--cached", "--binary", base))
    git("reset", "-q", "--hard")
    (repo / "a/three/three-1.ebuild").write_text("ours, meanwhile\n")
    git("commit", "-qam", "meanwhile")
    groups = [group("a/one-2"), group("a/two-2"), group("a/three-2")]
    (plan / "plan.json").write_text(json.dumps({"base": base, "groups": groups, "refused": [["a/four", "2", "no\trecipe"]], "jobs": []}))
    entries = {}
    for n in ("one", "two", "three"):
        (candidate / "a").mkdir(parents=True, exist_ok=True)
        (candidate / f"a/{n}").write_text(n)
        entries[block(f"a/{n}-2", PATH=f"a/{n}", SLOT="0")] = candidate
    (candidate / "a/five").write_text("five")
    entries[block("a/five-1", PATH="a/five", SLOT="0", RDEPEND=">=a/two-2")] = candidate
    groups.append(group("a/five-1"))
    au.write(candidate, "PACKAGES: 0", entries)
    (candidate / "gate.json").write_text(json.dumps({"good": groups, "failed": []}))
    (tmp_path / "broken").write_text("a/two\ttwo does not start\n")
    a = argparse.Namespace(plan=plan, candidate=candidate, broken=tmp_path / "broken", out=tmp_path / "out")
    assert au.finish(a) == 0
    assert "updated: a/five-1" not in capsys.readouterr().out  # built against a/two-2
    assert [f.name for f in (repo / "a/one").iterdir()] == ["one-2.ebuild"]
    assert [f.name for f in (repo / "a/two").iterdir()] == ["two-1.ebuild"]
    assert (repo / "a/three/three-1.ebuild").read_text() == "ours, meanwhile\n"
    assert (repo / "IMPORTS").read_text().splitlines()[1:] == ["a/one-2\tgentoo@2\te", "a/two-1\tgentoo@1\td", "a/three-1\tgentoo@1\td"]
    assert (tmp_path / "out/a/one").exists() and not (tmp_path / "out/a/two").exists()
    later = (datetime.date.today() + datetime.timedelta(au.WAIT)).isoformat()
    assert au.read_held(au.HELD.read_text()) == {("a/two", "2"): (later, "a/two: two does not start"), ("a/four", "2"): (later, "no recipe")}


def test_a_system_that_does_not_start_publishes_nothing(main_branch, tmp_path):
    top, repo, git = main_branch
    plan, candidate = tmp_path / "plan", tmp_path / "candidate"
    plan.mkdir()
    candidate.mkdir()
    (plan / "changes.patch").write_text("")
    groups = [group("a/one-1"), group("a/two-1")]
    (plan / "plan.json").write_text(json.dumps({"base": git("rev-parse", "HEAD").strip(), "groups": groups, "refused": [], "jobs": []}))
    au.write(candidate, "PACKAGES: 0", {})
    (candidate / "gate.json").write_text(json.dumps({"good": groups, "failed": []}))
    (tmp_path / "broken").write_text("*\tthe system does not start\n")
    au.finish(argparse.Namespace(plan=plan, candidate=candidate, broken=tmp_path / "broken", out=tmp_path / "out"))
    day = datetime.date.today()
    assert [v[0] for v in au.read_held(au.HELD.read_text()).values()] == [
        (day + datetime.timedelta(1)).isoformat(), (day + datetime.timedelta(2)).isoformat()]
    assert not git("status", "--short", "repo")
    # A machine that gives no answer twice: a week, and not with the same others.
    (plan / "plan.json").write_text(json.dumps({"base": git("rev-parse", "HEAD").strip(), "groups": [], "jobs": [],
                                                "refused": [["a/four", "1", au.NO_FAULT]]}))
    (candidate / "gate.json").write_text(json.dumps({"good": [], "failed": []}))
    for days in (0, 7):
        au.finish(argparse.Namespace(plan=plan, candidate=candidate, broken=tmp_path / "none", out=tmp_path / "out"))
        assert au.read_held(au.HELD.read_text())["a/four", "1"][0] == (day + datetime.timedelta(days)).isoformat()


def diff(old, new, name="f"):
    return f"--- a/{name}\n+++ b/{name}\n@@ -1 +1 @@\n-{old}\n+{new}\n"


@pytest.fixture
def a_recipe_with_our_patches(main_branch, tmp_path, monkeypatch):
    """PACKAGE -> its update from 1-r1 to 2, where f has one of our changes already."""
    top, repo, git = main_branch
    monkeypatch.setattr(au.ig, "copy_licenses", lambda *a: None)
    (repo / "profiles/yoicore/amd64").mkdir(parents=True)

    def update(cp, more="", theirs="\n"):
        name = cp.split("/")[1]
        line = '\t"${FILESDIR}/%s.patch"\n'
        base = "EAPI=8\nPATCHES=(\n" + line % "${PN}-theirs" + ")\n\n"
        ours = base.replace(")\n", line % "${P}-keep" + line % "${PN}-taken" + more + ")\n")
        (repo / cp / "files").mkdir(parents=True)
        (repo / cp / f"{name}-1-r1.ebuild").write_text(ours)
        for patch, text in (("1-keep", diff("good", "better", "g")), ("taken", diff("old", "new")), ("odd", diff("other", "x"))):
            (repo / cp / f"files/{name}-{patch}.patch").write_text(text)
        (repo / "IMPORTS").write_text(f"{cp}-1-r1\tgentoo@1\td\n")
        tree = tmp_path / "tree"
        (tree / cp).mkdir(parents=True)
        (tree / "eclass").mkdir()
        (tree / cp / f"{name}-2.ebuild").write_text("EAPI=8" + theirs + "PATCHES=(\n)\n\n")
        monkeypatch.setattr(au, "download", lambda url: base.encode() if url.endswith("-1.ebuild") else None)

        def emerge(*arguments, DISTDIR):
            source = tmp_path / "source" / f"{name}-2"
            source.mkdir(parents=True)
            (source / "f").write_text("new\n")
            (source / "g").write_text("good\n")
            Path(DISTDIR).mkdir()
            subprocess.run(["tar", "-cf", f"{DISTDIR}/{name}-2.tar", "-C", source.parent, source.name], check=True)
            return subprocess.CompletedProcess(arguments, 0)
        monkeypatch.setattr(au, "emerge", emerge)
        recipes = au.Recipes.__new__(au.Recipes)
        recipes.trees, recipes.heads = {"gentoo": tree}, {"gentoo": "2"}
        recipes.update(cp, "1-r1", "2")
        return (repo / cp / f"{name}-2.ebuild").read_text()
    return update


def test_our_patches_go_along_as_long_as_they_are_needed(a_recipe_with_our_patches):
    assert a_recipe_with_our_patches("a/b") == 'EAPI=8\nPATCHES=(\n)\n\n\nPATCHES+=(\n\t"${FILESDIR}/b-1-keep.patch"\n)\n'


def test_one_that_does_not_fit_stops_the_update(a_recipe_with_our_patches):
    with pytest.raises(au.Refused, match="our b-odd.patch does not fit"):
        a_recipe_with_our_patches("a/b", more='\t"${FILESDIR}/${PN}-odd.patch"\n')


def test_but_not_a_release_of_kde(a_recipe_with_our_patches):
    text = a_recipe_with_our_patches("kde-apps/b", more='\t"${FILESDIR}/${PN}-odd.patch"\n')
    assert "b-1-keep.patch" in text and "# b-odd.patch\n" in text and '/b-odd.patch"' not in text
