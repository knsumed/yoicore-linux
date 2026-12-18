#!/usr/bin/env python3
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Extract the commands of Linux From Scratch chapters 5-7 into scripts.

yoiCore's stage0 is LFS chapters 5-7 exactly as the book gives them
(architecture §4).  Instead of retyping the book, this tool downloads the
book pages, extracts every `<pre class="userinput">` block, and writes one
script per page, plus `order.tsv` describing how and where each script runs:

    context   lfs     as the unprivileged `lfs` user with the LFS environment
              host    as root on the host (mounts, ownership)
              chroot  as root inside the LFS chroot

The LFS book states that its computer instructions may be extracted under
the MIT License; the generated directory contains that license (LICENSE.MIT).

A few blocks are interactive or are replaced by bootstrap/build-stage0.sh
(entering the chroot, `su - lfs`, backups, test users); they are skipped and
listed in each script as comments, so the diff against the book stays visible.
"""

from __future__ import annotations

import argparse
import html
import re
import sys
import urllib.request
from pathlib import Path

BASE = "https://www.linuxfromscratch.org/lfs/view/{version}"

# Blocks never run by the automated build (matched against the whole block).
SKIP_PATTERNS = [
    (r"^chroot \"\$LFS\"", "entering the chroot is done by build-stage0.sh"),
    (r"^exec /usr/bin/bash --login$", "interactive shell restart, not needed"),
    (r"^exit$", "leaving the chroot is done by build-stage0.sh"),
    (r"^mountpoint -q \$LFS/dev/shm", "unmounting is done by build-stage0.sh"),
    (r"^cd \$LFS\ntar -cJpf", "backup of the temporary system: optional, not automated"),
    (r"tester", "test-suite user for chapter 8, which yoiCore replaces with Portage"),
]

# Pages taken from other chapters.  Chapter 2 provides the host check; three
# chapter 8 pages give the stage0 Python the zlib and bz2 modules and build
# ninja, which Portage's meson build needs (yoiCore addition, architecture §4).
HOST_CHECK_PAGE = ("chapter02/hostreqs.html", "Host System Requirements (version-check.sh)")
EXTRA_PAGES = [
    ("chapter08/zlib.html", "Zlib (stage0 addition for Portage)"),
    ("chapter08/bzip2.html", "Bzip2 (stage0 addition for Portage)"),
    ("chapter07/Python.html", "Python rebuilt with zlib and bz2 (stage0 addition)"),
    ("chapter08/ninja.html", "Ninja (stage0 addition for Portage)"),
]
EXTRA_TITLES = {  # tarball lookup for the extra pages
    "chapter08/zlib.html": "zlib-", "chapter08/bzip2.html": "bzip2-",
    "chapter07/Python.html": "Python-", "chapter08/ninja.html": "ninja-",
}

# Pages that are not packages (no tarball) and the context they run in.
SPECIAL_CONTEXT = {
    "chapter07/changingowner.html": "host",
    "chapter07/kernfs.html": "host",
    "chapter07/chroot.html": "host",
}


def fetch(url: str) -> str:
    req = urllib.request.Request(url, headers={"User-Agent": "yoicore-bootstrap/0.1"})
    with urllib.request.urlopen(req, timeout=60) as resp:
        return resp.read().decode("utf-8")


def toc(index_html: str) -> list[tuple[str, str]]:
    pages = []
    for m in re.finditer(r'<a href="(chapter0[5-7]/[^"]+)">(.*?)</a>', index_html, re.S):
        title = html.unescape(re.sub(r"\s+", " ", re.sub(r"<[^>]+>", "", m.group(2)))).strip()
        pages.append((m.group(1), title))
    return pages


def blocks(page_html: str) -> list[str]:
    out = []
    for b in re.findall(r'<pre class="userinput">(.*?)</pre>', page_html, re.S):
        text = html.unescape(re.sub(r"<[^>]+>", "", b)).strip("\n")
        out.append(text)
    return out


def skip_reason(block: str) -> str | None:
    for pattern, reason in SKIP_PATTERNS:
        if re.search(pattern, block, re.M):
            return reason
    return None


def tarball_for(title: str, tarballs: list[str]) -> str | None:
    """'Libstdc++ from GCC-15.2.0' -> 'gcc-15.2.0.tar.xz' (case-insensitive)."""
    for name, ver in re.findall(r"([A-Za-z][A-Za-z0-9+_]*(?:-[A-Za-z][A-Za-z0-9+_]*)*)-(\d[\w.]*(?:-\d+)?)",
                                title):
        stem = f"{name}-{ver}".lower()
        for t in tarballs:
            if t.lower().startswith(stem + ".tar") or t.lower().startswith(stem + ".tgz"):
                return t
    return None


def context_for(page: str) -> str:
    if page in SPECIAL_CONTEXT:
        return SPECIAL_CONTEXT[page]
    return "chroot" if page.startswith("chapter07/") else "lfs"


def render(version: str, page: str, title: str, ctx: str, tarball: str | None,
           kept: list[str], skipped: list[tuple[str, str]]) -> str:
    head = [
        "#!/bin/bash",
        f"# {title}",
        f"# Extracted from Linux From Scratch {version} (SysV) by extract_lfs.py:",
        f"#   {BASE.format(version=version)}/{page}",
        "# LFS computer instructions are licensed under the MIT License; see LICENSE.MIT.",
        f"# context: {ctx}",
        f"# tarball: {tarball or '-'}",
        "",
    ]
    for block, reason in skipped:
        head.append(f"# SKIPPED ({reason}):")
        head += ["#   " + line for line in block.splitlines()]
        head.append("")
    body = "\n\n".join(kept)
    return "\n".join(head) + body + "\n"


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--version", default="12.4")
    ap.add_argument("--book", default="stable", help="URL path of the book (stable, 12.4, ...)")
    ap.add_argument("--out", type=Path, default=Path(__file__).resolve().parent)
    args = ap.parse_args(argv)

    base = BASE.format(version=args.book)
    outdir = args.out / args.version
    outdir.mkdir(parents=True, exist_ok=True)

    index = fetch(f"{base}/index.html")
    if f"Version {args.version}" not in index:
        print(f"error: {base} is not LFS {args.version}", file=sys.stderr)
        return 1
    wget_list = fetch(f"{base}/wget-list-sysv")
    md5sums = fetch(f"{base}/md5sums")
    (outdir / "wget-list-sysv").write_text(wget_list)
    (outdir / "md5sums").write_text(md5sums)
    tarballs = [u.rsplit("/", 1)[-1] for u in wget_list.split()]

    mit = re.search(r"Copyright ©.*?SOFTWARE\.", html.unescape(re.sub(r"<[^>]+>", "",
                    fetch(f"{base}/appendices/mit.html"))), re.S)
    if not mit:
        print("error: MIT license text not found", file=sys.stderr)
        return 1
    license_text = re.sub(r"[ \t]+", " ", re.sub(r"\n\s*\n\s*", "\n\n", mit.group(0)))
    (outdir / "LICENSE.MIT").write_text(
        "Commands in this directory are extracted from the Linux From Scratch book\n"
        f"(version {args.version}), whose computer instructions are under the MIT License:\n\n"
        + "\n".join(l.strip() for l in license_text.splitlines()) + "\n")

    rows = ["# seq\tcontext\tscript\ttarball\ttitle"]
    page, title = HOST_CHECK_PAGE
    kept = blocks(fetch(f"{base}/{page}"))
    (outdir / "00-02-hostreqs.sh").write_text(render(args.version, page, title, "host", None, kept, []))
    rows.append(f"00\thost\t00-02-hostreqs.sh\t-\t{title}")

    pages = [(p, t, None) for p, t in toc(index)]
    pages += [(p, t, "extra") for p, t in EXTRA_PAGES]
    seq = 0
    for page, title, kind in pages:
        if page.endswith("introduction.html"):
            continue
        kept, skipped = [], []
        for b in blocks(fetch(f"{base}/{page}")):
            reason = skip_reason(b)
            (skipped.append((b, reason)) if reason else kept.append(b))
        ctx = "chroot" if kind == "extra" else context_for(page)
        if kind == "extra":
            prefix = EXTRA_TITLES[page]
            tarball = next((t for t in tarballs if t.startswith(prefix)), None)
            if tarball is None:
                print(f"error: no tarball for {page}", file=sys.stderr)
                return 1
        else:
            tarball = tarball_for(title, tarballs) if page not in SPECIAL_CONTEXT and \
                not page.endswith(("creatingdirs.html", "createfiles.html", "cleanup.html")) \
                else None
        seq += 1
        tag = "yc" if kind == "extra" else page.split('/')[0][-2:]
        name = f"{seq:02d}-{tag}-{Path(page).stem.lower()}.sh"
        (outdir / name).write_text(render(args.version, page, title, ctx, tarball, kept, skipped))
        rows.append(f"{seq:02d}\t{ctx}\t{name}\t{tarball or '-'}\t{title}")
        print(f"{name:42} {ctx:6} {tarball or '-'}")
    (outdir / "order.tsv").write_text("\n".join(rows) + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
