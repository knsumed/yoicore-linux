#!/usr/bin/env python3
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Per-package report of a build run (architecture §7.2, roadmap §3.2).

Inputs:
  - Portage's emerge.log: start and completion time of every merge;
  - the disk samples written by pipeline/measure.sh;
  - the vdb (installed SIZE) and PKGDIR (binpkg size).

For each package merged in [--since, --until]:
  seconds   wall time between ">>> emerge" and "::: completed emerge"
  peak_mb   maximum disk used during the build minus the value just before it
  inst_mb   installed size (vdb SIZE, the value qsize reports)
  pkg_mb    size of the newest GPKG of that version in PKGDIR
  status    ok | failed (started, never completed)
"""

from __future__ import annotations

import argparse
import csv
import re
import sys
from dataclasses import dataclass
from pathlib import Path

_LINE_RE = re.compile(
    r"^(?P<t>\d+):\s+(?P<kind>>>> emerge|::: completed emerge) \(\d+ of \d+\) "
    r"(?P<cpv>[\w+.-]+/[\w+.-]+?)(?:::[\w-]+)? to (?P<root>\S+)")


@dataclass
class Merge:
    cpv: str
    start: int
    end: int | None = None
    peak_kib: int | None = None
    inst_bytes: int | None = None
    pkg_bytes: int | None = None

    @property
    def status(self) -> str:
        return "ok" if self.end is not None else "failed"

    @property
    def seconds(self) -> int | None:
        return None if self.end is None else self.end - self.start


def parse_emerge_log(text: str, since: int = 0, until: int | None = None) -> list[Merge]:
    merges: list[Merge] = []
    open_: dict[str, Merge] = {}
    for line in text.splitlines():
        m = _LINE_RE.match(line)
        if not m:
            continue
        t = int(m["t"])
        if t < since or (until is not None and t > until):
            continue
        cpv = m["cpv"]
        if m["kind"] == ">>> emerge":
            merge = Merge(cpv, t)
            merges.append(merge)
            open_[cpv] = merge
        elif cpv in open_:
            open_.pop(cpv).end = t
    return merges


def read_samples(path: Path) -> list[tuple[int, int]]:
    out = []
    with path.open(newline="") as f:
        for row in csv.DictReader(f):
            out.append((int(row["epoch"]), int(row["used_kib"])))
    return sorted(out)


def peak_kib(samples: list[tuple[int, int]], start: int, end: int | None) -> int | None:
    """Max used during [start, end] minus the last sample at or before start."""
    if not samples:
        return None
    before = [u for t, u in samples if t <= start]
    base = before[-1] if before else samples[0][1]
    stop = end if end is not None else samples[-1][0]
    during = [u for t, u in samples if start <= t <= stop]
    if not during:
        return None
    return max(0, max(during) - base)


def split_cpv(cpv: str) -> tuple[str, str, str]:
    cat, pf = cpv.split("/", 1)
    m = re.match(r"^(.+?)-(\d.*)$", pf)
    pn = m.group(1) if m else pf
    return cat, pn, pf


def installed_bytes(vdb: Path, cpv: str) -> int | None:
    f = vdb / cpv / "SIZE"
    try:
        return int(f.read_text().split()[0])
    except (OSError, ValueError, IndexError):
        return None


def binpkg_bytes(pkgdir: Path, cpv: str) -> int | None:
    cat, pn, pf = split_cpv(cpv)
    cands = list((pkgdir / cat / pn).glob(f"{pf}-[0-9]*.gpkg.tar"))
    cands += list((pkgdir / cat).glob(f"{pf}.gpkg.tar"))
    if not cands:
        return None
    return max(cands, key=lambda p: p.stat().st_mtime).stat().st_size


def fmt_time(s: int | None) -> str:
    if s is None:
        return "—"
    if s < 60:
        return f"{s} s"
    if s < 3600:
        return f"{s // 60} min {s % 60:02d} s"
    return f"{s // 3600} h {(s % 3600) // 60:02d} min"


def fmt_mb(b: int | None) -> str:
    if b is None:
        return "—"
    mb = b / 1e6
    return f"{mb / 1000:.1f} GB" if mb >= 1000 else f"{mb:.0f} MB" if mb >= 10 else f"{mb:.1f} MB"


def build_report(args) -> list[Merge]:
    merges = parse_emerge_log(Path(args.emerge_log).read_text(errors="replace"),
                              args.since, args.until)
    samples = read_samples(Path(args.samples)) if args.samples else []
    for m in merges:
        m.peak_kib = peak_kib(samples, m.start, m.end)
        if m.status == "ok":
            m.inst_bytes = installed_bytes(Path(args.vdb), m.cpv)
            m.pkg_bytes = binpkg_bytes(Path(args.pkgdir), m.cpv)
    return merges


def write_csv(merges: list[Merge], path: Path) -> None:
    with path.open("w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["cpv", "status", "seconds", "peak_mb", "inst_mb", "pkg_mb"])
        for m in merges:
            mb = lambda b: "" if b is None else f"{b / 1e6:.1f}"  # noqa: E731
            w.writerow([m.cpv, m.status, "" if m.seconds is None else m.seconds,
                        "" if m.peak_kib is None else f"{m.peak_kib * 1024 / 1e6:.1f}",
                        mb(m.inst_bytes), mb(m.pkg_bytes)])


def markdown(merges: list[Merge]) -> str:
    lines = ["| Package | Status | Time (measured) | Peak (measured) | Inst. (measured) | Pkg (measured) |",
             "|---|---|---|---|---|---|"]
    for m in merges:
        peak = None if m.peak_kib is None else m.peak_kib * 1024
        lines.append(f"| {m.cpv} | {m.status} | {fmt_time(m.seconds)} | {fmt_mb(peak)} | "
                     f"{fmt_mb(m.inst_bytes)} | {fmt_mb(m.pkg_bytes)} |")
    total = sum(m.seconds or 0 for m in merges)
    peaks = [m.peak_kib for m in merges if m.peak_kib is not None]
    lines.append(f"| **Total / max** | | **{fmt_time(total)}** | "
                 f"**{fmt_mb(max(peaks) * 1024) if peaks else '—'}** | | |")
    return "\n".join(lines) + "\n"


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--emerge-log", default="/var/log/emerge.log")
    ap.add_argument("--samples", help="CSV written by pipeline/measure.sh")
    ap.add_argument("--since", type=int, default=0)
    ap.add_argument("--until", type=int)
    ap.add_argument("--vdb", default="/var/db/pkg")
    ap.add_argument("--pkgdir", default="/var/cache/binpkgs")
    ap.add_argument("--csv", type=Path)
    ap.add_argument("--markdown", type=Path)
    args = ap.parse_args(argv)

    merges = build_report(args)
    if args.csv:
        write_csv(merges, args.csv)
    md = markdown(merges)
    if args.markdown:
        args.markdown.write_text(md)
    else:
        sys.stdout.write(md)
    return 1 if any(m.status == "failed" for m in merges) else 0


if __name__ == "__main__":
    sys.exit(main())
