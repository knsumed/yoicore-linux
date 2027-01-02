#!/usr/bin/env python3
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""What is out of date in ::yoicore: a report in Markdown (architecture C77).

Compares every ebuild with the newest one of the same slot in Gentoo and GURU,
the kernel with kernel.org, the packages of AUTHORS with their authors, and the
versions with Gentoo's security advisories
(GLSA).  Changes nothing: tools/import_gentoo.py imports the new version.

Usage: tools/watch.py GENTOO GURU [--repo DIR] [--kernels releases.json]
  GENTOO  checkout of github.com/gentoo-mirror/gentoo (it has metadata/glsa)
Exit status: 1 when something urgent is out of date (a security advisory, the
kernel, or a package of URGENT or AUTHORS), so that GitHub sends the maintainer an email.
"""

from __future__ import annotations

import argparse
import functools
import json
import re
import subprocess
import sys
import time
import urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path

import import_gentoo as ig

KERNEL = "sys-kernel/vanilla-kernel"
LIBC = "sys-libs/glibc"
# Exposed to the network or to other users' files on every system.
URGENT = {
    "app-admin/sudo", "app-arch/xz-utils", "app-crypt/gnupg", "app-misc/ca-certificates",
    "dev-libs/expat", "dev-libs/libxml2", "dev-vcs/git", "media-libs/gstreamer",
    "net-libs/gnutls",
    "net-misc/curl", "net-misc/openssh", "net-misc/rsync", "net-wireless/wpa_supplicant",
    "sys-libs/glibc", "sys-libs/pam", "www-client/firefox-bin",
}
# They open files and pages of strangers, and Gentoo and GURU update them late: where
# their authors list the versions, and how one looks there.  Urgent, except REPAIRED_HERE.
AUTHORS = {
    "app-text/calibre": ("https://github.com/kovidgoyal/calibre/info/refs?service=git-upload-pack",
                         r"refs/tags/v(\d[\d.]*)\n"),
    # Only its long-term branch, repaired until April 2030: Gentoo tests OpenSSL 4 in the same slot.
    "dev-libs/openssl": ("https://github.com/openssl/openssl/info/refs?service=git-upload-pack",
                         r"refs/tags/openssl-(3\.5\.\d+)\n"),
    # Only its long-term branch, which is repaired until July 2027.
    "media-gfx/blender": ("https://download.blender.org/source/", r'href="[^"]*blender-(4\.5\.\d+)\.tar\.xz"'),
    "app-office/libreoffice-bin": ("https://download.documentfoundation.org/libreoffice/stable/", r'href="(\d[\d.]*)/"'),
    "www-client/waterfox-bin": ("https://github.com/BrowserWorks/waterfox/info/refs?service=git-upload-pack",
                                r"refs/tags/(\d[\d.]*)\n"),
    "www-client/zen-bin": ("https://github.com/zen-browser/desktop/info/refs?service=git-upload-pack",
                           r"refs/tags/(\d[\d.]*b)\n"),
}
# Versions of AUTHORS that carry the security repairs themselves, because the new version needs
# other packages first: listed, but the run does not fail.  Our next version is urgent again.
REPAIRED_HERE = {("app-text/calibre", "8.15.0")}
# Advisories read by hand that do not concern our version.
NOT_CONCERNED = {
    ("dev-php/composer", "202508-06"),  # says every version: Gentoo dropped the package
    ("dev-util/xdelta", "201701-40"),   # the bug is in xdelta 3; Gentoo keeps 1.x too
}


def upstream_of(imports: str) -> dict[str, str]:
    """cat/pkg-version -> "gentoo" or "guru", from the IMPORTS file."""
    lines = (line.split("\t") for line in imports.splitlines() if line and line[0] != "#")
    return {f[0]: f[1].split("@")[0] for f in lines}


def moved(trees: list[Path]) -> dict[str, str]:
    """Old cat/pkg -> its name of now, from the profiles/updates (1Q-2026, 2Q-2026...) of these trees."""
    out: dict[str, str] = {}
    for tree in trees:
        for f in sorted((tree / "profiles/updates").glob("?Q-*"), key=lambda f: (f.name[3:], f.name)):
            for line in f.read_text().splitlines():
                if line.startswith("move "):
                    _, old, new = line.split()
                    out = {k: new if v == old else v for k, v in out.items()} | {old: new}
    return out


def no_revision(ver: str) -> str:
    return re.sub(r"-r\d+$", "", ver)


def newest(pkgdir: Path, slot: str | None, eclasses: list[Path], arch: str = "amd64") -> str | None:
    """The newest version for amd64 in that slot, stable ones first (C45); "~amd64": the testing ones only."""
    try:
        return ig.choose_version(pkgdir, arch, allow_testing=True, slot=slot, eclass_dirs=eclasses)[0]
    except (SystemExit, ValueError):
        return None


def newest_of_authors(cp: str) -> str:
    """The newest version that the authors of a package of AUTHORS list."""
    url, version = AUTHORS[cp]
    with urllib.request.urlopen(url, timeout=60) as r:
        return max(re.findall(version, r.read().decode()), key=functools.cmp_to_key(ig.vercmp))


def repairs(pkgdir: Path, ver: str) -> str | None:
    """A newer revision of our version, or what is wrong with it: the C library stays on its
    version, whose revisions bring the security repairs, until a rebuild moves it (C111)."""
    revs = [v for v in (ig.ebuild_version(pkgdir.name, e) for e in pkgdir.glob("*.ebuild"))
            if no_revision(v) == no_revision(ver)]
    if not revs:
        return f"{no_revision(ver)} is no longer repaired"
    best = max(revs, key=functools.cmp_to_key(ig.vercmp))
    return best if ig.vercmp(best, ver) > 0 else None


def kernel(ours: str, releases: dict) -> str | None:
    """What is wrong with our kernel, by kernel.org's releases.json."""
    branch = ".".join(ours.split(".")[:2])
    for r in releases["releases"]:
        if r["version"].startswith(branch + ".") and r["moniker"] in ("stable", "longterm"):
            if r["iseol"]:
                return f"branch {branch} is no longer maintained"
            return r["version"] if ig.vercmp(r["version"], ours) > 0 else None
    return f"branch {branch} is no longer listed by kernel.org"


def in_range(ver: str, el: ET.Element) -> bool:
    """One <vulnerable> or <unaffected> of a GLSA; r* compare revisions of one version."""
    op, limit = el.get("range", ""), (el.text or "").strip()
    if limit.endswith("*"):
        return op.endswith("eq") and ver.startswith(limit[:-1])
    if op.startswith("r"):
        if no_revision(ver) != no_revision(limit):
            return False
        op = op[1:]
    order = ig.vercmp(ver, limit)
    return {"lt": order < 0, "le": order <= 0, "eq": order == 0, "ge": order >= 0, "gt": order > 0}[op]


def advisories(gentoo: Path) -> list[tuple[str, str, ET.Element]]:
    """(advisory, title, <package>) of every GLSA."""
    out = []
    for f in sorted((gentoo / "metadata/glsa").glob("glsa-*.xml")):
        root = ET.parse(f).getroot()
        out += [(root.get("id", ""), root.findtext("title", ""), p) for p in root.iter("package")]
    if not out:
        raise SystemExit(f"error: no advisories in {gentoo}/metadata/glsa")
    return out


def affected(ver: str, slot: str | None, package: ET.Element) -> bool:
    if package.get("arch", "*") != "*" and "amd64" not in package.get("arch", "").split():
        return False

    def hit(tag: str) -> bool:
        return any(e.get("slot", "*") in ("*", slot) and in_range(ver, e) for e in package.iter(tag))
    return hit("vulnerable") and not hit("unaffected")


def expiring(colons: str, now: float) -> list[str]:
    """The signing subkeys to extend now: a computer needs months to get the new key with an update."""
    fields = [line.split(":") for line in colons.splitlines()]
    return [f"signing key {f[4]}: extend it before {time.strftime('%Y-%m-%d', time.gmtime(int(f[6])))} (docs/signing.md, 4)"
            for f in fields if f[0] == "sub" and f[6] and int(f[6]) - now < 180 * 86400]


def flathub_key(ours: str, theirs: str) -> list[str]:
    """Flathub renewed its key: computers need ours before the old one ends (C80)."""
    def key(text: str) -> list[str]:
        return [line for line in text.splitlines() if line.startswith("GPGKey=")]
    return ["sys-apps/flatpak: Flathub has a new key, take its flathub.flatpakrepo"] if key(ours) != key(theirs) else []


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("gentoo", type=Path)
    ap.add_argument("guru", type=Path)
    ap.add_argument("--repo", type=Path, default=Path(__file__).resolve().parent.parent / "repo/yoicore")
    ap.add_argument("--kernels", type=Path, help="kernel.org's releases.json (default: download it)")
    a = ap.parse_args(argv)
    if a.kernels:
        releases = json.loads(a.kernels.read_text())
    else:
        with urllib.request.urlopen("https://www.kernel.org/releases.json", timeout=60) as r:
            releases = json.load(r)
    glsas: dict[str, list] = {}
    for glsa, title, package in advisories(a.gentoo):
        glsas.setdefault(package.get("name", ""), []).append((glsa, title, package))

    upstreams = {"gentoo": a.gentoo, "guru": a.guru}
    eclasses = [a.gentoo / "eclass", a.guru / "eclass"]
    source = upstream_of((a.repo / "IMPORTS").read_text())
    moves = moved([a.gentoo, a.guru])
    urgent, behind, testing, renamed, gone, compared = [], [], [], [], [], 0
    for asc in sorted((a.repo / "sec-keys/openpgp-keys-yoicore/files").glob("*.asc"))[-1:]:
        urgent += expiring(subprocess.run(["gpg", "--batch", "--show-keys", "--with-colons", asc], check=True,
                                          capture_output=True, text=True).stdout, time.time())
    try:
        ours = (a.repo / "sys-apps/flatpak/files/flathub.flatpakrepo").read_text()
        with urllib.request.urlopen("https://dl.flathub.org/repo/flathub.flatpakrepo", timeout=60) as r:
            urgent += flathub_key(ours, r.read().decode())
    except OSError as e:
        print(f"Flathub's key was not compared: {e}", file=sys.stderr)
    for eb in sorted(a.repo.glob("*/*/*.ebuild")):
        cp = f"{eb.parent.parent.name}/{eb.parent.name}"
        ver = ig.ebuild_version(eb.parent.name, eb)
        slot = ig.ebuild_slot(eb.read_text(), ver, eb.parent.name)
        for glsa, title, package in glsas.get(cp, []):
            if (cp, glsa) not in NOT_CONCERNED and affected(ver, slot, package):
                urgent.append(f"{cp} {ver}: security advisory [{glsa}](https://security.gentoo.org/glsa/{glsa}), {title}")
        if cp == KERNEL:
            if new := kernel(no_revision(ver), releases):
                urgent.append(f"{cp} {ver}: {new}")
            continue
        if cp in AUTHORS:
            compared += 1
            if ig.vercmp(new := newest_of_authors(cp), no_revision(ver)) > 0:
                (behind if (cp, no_revision(ver)) in REPAIRED_HERE else urgent).append(f"{cp} {ver}: {new}")
            continue
        tree = upstreams.get(source.get(f"{cp}-{ver}", ""))
        if tree is None:
            continue
        compared += 1
        if not (tree / cp).is_dir():
            if cp in moves:
                renamed.append(f"{cp} {ver}: `move {cp} {moves[cp]}` (repo/yoicore/profiles/moves)")
            else:
                gone.append(f"{cp} {ver}")
            continue
        new = newest(tree / cp, slot, eclasses)
        if cp == LIBC and (new_rev := repairs(tree / cp, ver)):
            urgent.append(f"{cp} {ver}: {new_rev}")
        # A revision of the same version is a repair of the recipe: ours has its own.
        if new and ig.vercmp(no_revision(new), no_revision(ver)) > 0:
            (urgent if cp in URGENT and cp != LIBC else behind).append(f"{cp} {ver}: {new}")
        # A security repair can wait for weeks before Gentoo calls it stable.
        elif (new := newest(tree / cp, slot, eclasses, "~amd64")) and ig.vercmp(no_revision(new), no_revision(ver)) > 0:
            (urgent if cp in URGENT and cp != LIBC else testing).append(f"{cp} {ver}: {new}")

    print(f"# Watch\n\n{compared} recipes compared: {len(urgent)} urgent, {len(behind)} behind, "
          f"{len(testing)} newer in testing, "
          f"{len(renamed)} renamed, {len(gone)} removed upstream.")
    for title, items in (("Urgent", urgent), ("Newer version upstream", behind),
                         ("Newer, still testing in Gentoo", testing),
                         ("Renamed upstream", renamed), ("Removed upstream", gone)):
        print(f"\n## {title} ({len(items)})\n")
        print("\n".join(f"- {i}" for i in items) or "Nothing.")
    return 1 if urgent else 0


if __name__ == "__main__":
    sys.exit(main())
