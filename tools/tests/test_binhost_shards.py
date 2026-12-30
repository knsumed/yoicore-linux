# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
import shutil
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
import binhost_shards as bs  # noqa: E402

HEAD = "ARCH: amd64\nPACKAGES: 9\nTIMESTAMP: 2"


def entry(cpv, build, slot="0", time=0):
    cat, pf = cpv.split("/")
    pn = pf.rsplit("-", 1)[0]
    return (f"BUILD_ID: {build}\nBUILD_TIME: {time}\nCPV: {cpv}\n"
            f"PATH: {cat}__{pn}__{pf}-{build}.gpkg.tar\nSLOT: {slot}")


def index(*entries):
    return HEAD + "\n\n" + "".join(e + "\n\n" for e in entries)


def test_key_strips_version_and_subslot():
    assert bs.key(entry("dev-libs/foo-bar-1.2-r3", 1, "2/2.1")) == ("dev-libs/foo-bar", "2")


def test_replace_in_place_new_to_first_with_room_and_keep_others(monkeypatch):
    monkeypatch.setattr(bs, "ROOM", 2)
    remote = {
        "packages": index(entry("a/x-1", 1), entry("a/y-1", 1)),
        "packages-2": index(entry("b/z-1", 1)),
    }
    local = index(entry("b/z-2", 1), entry("c/new-1", 1), entry("a/y-1", 1))
    out, up, dele = bs.merge(local, remote, ["packages", "packages-2"])
    assert "CPV: a/x-1" in out["packages"] and "CPV: a/y-1" in out["packages"]
    assert "CPV: b/z-2" in out["packages-2"] and "CPV: b/z-1" not in out["packages-2"]
    assert "CPV: c/new-1" in out["packages-2"]
    assert dele == {"packages": [], "packages-2": ["b__z__z-1-1.gpkg.tar"]}
    assert up["packages"] == ["a__y__y-1-1.gpkg.tar"]
    assert "PACKAGES: 2" in out["packages-2"].split("\n\n")[0]


def test_no_room_is_an_error(monkeypatch):
    monkeypatch.setattr(bs, "ROOM", 1)
    try:
        bs.merge(index(entry("a/x-1", 1), entry("a/y-1", 1)), {}, ["packages"])
    except ValueError as exc:
        assert "add a shard" in str(exc)
    else:
        raise AssertionError("expected ValueError")


def test_newest_build_wins_and_older_builds_are_deleted():
    remote = {"packages": index(entry("a/y-1", 1, time=10), entry("a/y-1", 2, time=20))}
    # The local PKGDIR also has the old build 1 and a newer build 3.
    local = index(entry("a/y-1", 1, time=10), entry("a/y-1", 3, time=30))
    out, up, dele = bs.merge(local, remote, ["packages"])
    assert out["packages"].count("CPV: a/y-1") == 1 and "BUILD_ID: 3" in out["packages"]
    assert up["packages"] == ["a__y__y-1-3.gpkg.tar"]
    assert sorted(dele["packages"]) == ["a__y__y-1-1.gpkg.tar", "a__y__y-1-2.gpkg.tar"]
    # A local build older than the published one does not replace it.
    out, up, dele = bs.merge(index(entry("a/y-1", 1, time=10)), remote, ["packages"])
    assert "BUILD_ID: 2" in out["packages"] and up["packages"] == []
    assert dele["packages"] == ["a__y__y-1-1.gpkg.tar"]


def test_keep_published_only_when_the_build_is_equivalent():
    remote = {"packages": index(entry("a/y-1", 1, time=10))}
    out, up, dele = bs.merge(index(entry("a/y-1", 2, time=20)), remote, ["packages"], True)
    assert "BUILD_ID: 1" in out["packages"] and up["packages"] == dele["packages"] == []
    other = entry("a/y-1", 2, time=20) + "\nUSE: ssl"
    out, up, dele = bs.merge(index(other), remote, ["packages"], True)
    assert "BUILD_ID: 2" in out["packages"] and dele["packages"] == ["a__y__y-1-1.gpkg.tar"]


def test_replacement_moves_when_the_release_cannot_hold_both_files(monkeypatch):
    monkeypatch.setattr(bs, "PEAK", 3)
    remote = {"packages": index(entry("a/x-1", 1), entry("a/y-1", 1))}
    local = index(entry("a/x-2", 1), entry("a/y-2", 1))
    out, up, dele = bs.merge(local, remote, ["packages", "packages-2"])
    assert up == {"packages": ["a__x__x-2-1.gpkg.tar"], "packages-2": ["a__y__y-2-1.gpkg.tar"]}
    assert "CPV: a/y" not in out["packages"] and "CPV: a/y-2" in out["packages-2"]
    assert dele["packages"] == ["a__x__x-1-1.gpkg.tar", "a__y__y-1-1.gpkg.tar"]


def test_a_late_build_of_an_old_version_does_not_come_back():
    remote = {"packages": index(entry("a/y-1.9-r4", 1, time=10))}
    late = index(entry("a/y-1.9-r3", 1, time=20))
    assert "CPV: a/y-1.9-r4" in bs.merge(late, remote, ["packages"])[0]["packages"]
    # Main went back to r3 on purpose.
    out, _, dele = bs.merge(late, remote, ["packages"], current=frozenset({"a/y-1.9-r3"}))
    assert "CPV: a/y-1.9-r3" in out["packages"] and dele["packages"] == ["a__y-1.9__y-1.9-r4-1.gpkg.tar"]


def test_a_package_without_a_recipe_goes():
    remote = {"packages": index(entry("a/x-1", 1), entry("a/x-y-1", 1))}
    local = index(entry("a/z-1", 1))
    out, up, dele = bs.merge(local, remote, ["packages"], current=frozenset({"a/x-2-r1"}))
    assert "CPV: a/x-1\n" in out["packages"] and "a/x-y" not in out["packages"] and "a/z" not in out["packages"]
    assert len(dele["packages"]) == 1 and up["packages"] == []


def test_a_package_without_a_recipe_stays_while_another_needs_it():
    remote = {"packages": index(
        entry("a/app-1", 1).rstrip("\n") + "\nRDEPEND: >=a/lib-2:0=[x] !a/block\n",
        entry("a/lib-2-r1", 1).rstrip("\n") + "\nPDEPEND: a/deep-er\n",
        entry("a/deep-er-3", 1), entry("a/block-1", 1))}
    out, _, deletes = bs.merge("", remote, ["packages"], current=frozenset({"a/app-1"}))
    assert [ln[5:] for ln in out["packages"].split("\n") if ln.startswith("CPV: ")] == ["a/app-1", "a/deep-er-3", "a/lib-2-r1"]
    assert len(deletes["packages"]) == 1 and "block" in deletes["packages"][0]


def test_descriptions_come_from_the_recipes(tmp_path):
    for name, text in (("x", 'DESCRIPTION="Plays\\n  \\"videos\\" for \\$1"'), ("y", 'DESCRIPTION="Virtual for ${PN}"'), ("z", "DESCRIPTION='New'")):
        (tmp_path / "a" / name).mkdir(parents=True)
        (tmp_path / "a" / name / f"{name}-1.ebuild").write_text(f"EAPI=8\\n{text}\\nSLOT=0\\n".replace("\\n", "\n"))
    texts = bs.descriptions(tmp_path)
    assert texts == {"a/x": 'Plays "videos" for $1', "a/z": "New"}
    remote = index(entry("a/x-1", 1), entry("a/z-1", 1).replace("PATH", "DESC: Old\nPATH"))
    out, up, _ = bs.merge(index(entry("a/y-1", 1)), {"packages": remote}, ["packages"], texts=texts)
    assert [bs.field(b, "DESC") for b in bs.blocks(out["packages"])[1]] == ['Plays "videos" for $1', "", "New"]
    # The index changes only when a recipe does.
    again, _, _ = bs.merge(index(), out, ["packages"], texts=texts)
    assert bs.blocks(again["packages"])[1] == bs.blocks(out["packages"])[1]


def test_another_file_under_a_published_name_gets_its_own(tmp_path):
    def build(d, sha, name="a/y/y-1-1.gpkg.tar"):
        (d / name).parent.mkdir(parents=True, exist_ok=True)
        (d / name).write_text(sha)
        block = f"BUILD_ID: 1\nBUILD_TIME: 5\nCPV: a/y-1\nMD5: m\nSHA1: {sha * 40}\nSIZE: 1\nSLOT: 0\nPATH: {name}"
        (d / "Packages").write_text(index(block))

    def publish(pkgdir):
        out = tmp_path / "out"
        shutil.rmtree(out, ignore_errors=True)
        assert bs.main(["", str(pkgdir), str(tmp_path / "remote"), str(out), "packages", "packages-2"]) == 0
        text = (out / "packages/Packages").read_text()
        files = {f.name: f.read_text() for f in (out / "packages").glob("*.tar")}
        assert list(files) == [bs.field(bs.blocks(text)[1][0], "PATH")]
        return text, files, (out / "packages.delete").read_text()

    remote = tmp_path / "remote/packages"
    build(remote, "a", "a__y__y-1-1.gpkg.tar")
    local = tmp_path / "pkgdir"
    build(local, "a")
    assert publish(local)[1:] == ({"a__y__y-1-1.gpkg.tar": "a"}, "")
    build(local, "b")
    text, files, deletes = publish(local)
    assert files == {"a__y__y-1-1.bbbbbbbbbbbb.gpkg.tar": "b"} and deletes == "a__y__y-1-1.gpkg.tar\n"
    # The next publication of this PKGDIR changes nothing.
    (remote / "Packages").write_text(text)
    assert publish(local)[1:] == (files, "")
    # The next build may have the plain name again; signed files keep their ending.
    build(local, "c")
    assert publish(local)[1:] == ({"a__y__y-1-1.gpkg.tar": "c"}, "a__y__y-1-1.bbbbbbbbbbbb.gpkg.tar\n")
    build(remote, "a", "y-1.signed.gpkg.tar")
    build(local, "b", "y-1.signed.gpkg.tar")
    assert list(publish(local)[1]) == ["y-1.bbbbbbbbbbbb.signed.gpkg.tar"]


def test_a_file_that_github_refuses_is_left_out(capsys):
    old, new = entry("a/big-1", 1), entry("a/big-2", 1) + "\nSIZE: 2147483648"
    out, up, _ = bs.merge(index(new, entry("a/ok-1", 1) + "\nSIZE: 2147483647"), {"packages": index(old)}, ["packages"])
    assert up["packages"] == ["a__ok__ok-1-1.gpkg.tar"]
    assert "CPV: a/big-1" in out["packages"] and "a/big-2" in capsys.readouterr().err
