#!/usr/bin/env python3
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Import one package (single version) from a Gentoo repository checkout
into ::yoicore, together with the eclasses it needs.

yoiCore keeps one version per package (architecture §6.1).  The importer:

  1. picks the highest version keyworded stable on amd64 (or --version),
  2. copies the ebuild, files/, metadata.xml and the Manifest,
  3. rewrites KEYWORDS to "amd64",
  4. copies every eclass reachable through `inherit` (recursively),
  5. appends a provenance line to repo/yoicore/IMPORTS.

Copyright headers are left untouched (GPL-2 requires it).  After import the
package is maintained independently; nothing is sent upstream.

The Gentoo checkout may be sparse: missing package directories are added
with `git sparse-checkout add`.
"""

from __future__ import annotations

import argparse
import datetime as _dt
import re
import shutil
import subprocess
import sys
from pathlib import Path

# --------------------------------------------------------------------------
# PMS version comparison (PMS §3.3), sufficient for choosing among ebuilds
# --------------------------------------------------------------------------

_VER_RE = re.compile(
    r"^(?P<num>\d+(?:\.\d+)*)(?P<letter>[a-z])?"
    r"(?P<suffixes>(?:_(?:alpha|beta|pre|rc|p)\d*)*)"
    r"(?:-r(?P<rev>\d+))?$"
)
_SUFFIX_ORDER = {"alpha": 0, "beta": 1, "pre": 2, "rc": 3, "p": 4}


def parse_version(ver: str):
    """Split a PMS version into (numbers, letter, suffixes, revision)."""
    m = _VER_RE.match(ver)
    if not m:
        raise ValueError(f"not a PMS version: {ver!r}")
    nums = m.group("num").split(".")
    suffixes = [(_SUFFIX_ORDER[n], int(v or 0))
                for n, v in re.findall(r"_(alpha|beta|pre|rc|p)(\d*)", m.group("suffixes"))]
    return nums, m.group("letter") or "", suffixes, int(m.group("rev") or 0)


def _sign(x, y) -> int:
    return (x > y) - (x < y)


def vercmp(a: str, b: str) -> int:
    """Compare two PMS versions (PMS 3.3). Returns -1, 0 or 1."""
    na, la, sa, ra = parse_version(a)
    nb, lb, sb, rb = parse_version(b)
    if (c := _sign(int(na[0]), int(nb[0]))):
        return c
    for x, y in zip(na[1:], nb[1:]):
        if x.startswith("0") or y.startswith("0"):
            c = _sign(x.rstrip("0"), y.rstrip("0"))
        else:
            c = _sign(int(x), int(y))
        if c:
            return c
    if (c := _sign(len(na), len(nb))):
        return c
    if (c := _sign(la, lb)):
        return c
    for x, y in zip(sa, sb):
        if (c := _sign(x, y)):
            return c
    if len(sa) != len(sb):
        longer, sign = (sa, 1) if len(sa) > len(sb) else (sb, -1)
        nxt = longer[min(len(sa), len(sb))]
        return sign if nxt[0] == _SUFFIX_ORDER["p"] else -sign
    return _sign(ra, rb)


def _cmp_key(ver: str):
    import functools
    return functools.cmp_to_key(vercmp)(ver)


# --------------------------------------------------------------------------
# Ebuild helpers
# --------------------------------------------------------------------------

# KEYWORDS at the start of a line, or behind a `[[ ... ]] &&` guard (qemu:
# `[[ "${PV}" != *_rc* ]] && KEYWORDS="..."`); the guard is kept on rewrite.
_KEYWORDS_RE = re.compile(
    r'^(?P<indent>[ \t]*(?:\[\[[^\n]*?\]\][ \t]*&&[ \t]*)?)KEYWORDS="(?P<kw>[^"]*)"', re.MULTILINE)
# `inherit` at the start of a line or after a shell separator, including
# conditional forms such as `7|8) inherit foo ;;` or `[[ ... ]] && inherit foo`.
_INHERIT_RE = re.compile(
    r"(?:^|[;)]|&&|\|\||\bthen\b|\belse\b|\bdo\b)[ \t]*inherit[ \t]+([^\n#;]+)",
    re.MULTILINE)


def ebuild_version(pkg: str, ebuild: Path) -> str:
    stem = ebuild.name[: -len(".ebuild")]
    prefix = pkg + "-"
    if not stem.startswith(prefix):
        raise ValueError(f"{ebuild.name} does not belong to {pkg}")
    return stem[len(prefix):]


def keywords(text: str) -> list[str]:
    m = _KEYWORDS_RE.search(text)
    return m.group("kw").split() if m else []


def inherited(text: str) -> list[str]:
    out: list[str] = []
    code = "\n".join(l for l in text.splitlines() if not l.lstrip().startswith("#"))
    for m in _INHERIT_RE.finditer(code):
        for tok in m.group(1).split():
            if tok.startswith("$") or tok in ("\\", "&&", "||", "inherit") or not re.match(r"^[\w.+-]+$", tok):
                continue
            out.append(tok)
    return out


def is_live(ver: str) -> bool:
    """9999, 1.2.9999-r1; but not 9999.320.0 (dev-perl/File-Slurp)."""
    return re.search(r"(^|\.)9{4,}(-r\d+)?$", ver) is not None


def unkeyworded_prerelease(text: str, ver: str) -> bool:
    """An _rc or _beta whose ebuild sets KEYWORDS only for releases (kodi, bitcoin-core)."""
    m = re.search(r"_(alpha|beta|pre|rc)\d*", ver)
    kw = _KEYWORDS_RE.search(text)
    return bool(m and kw and kw.group("indent")
                and re.search(rf"\[\[[^\n]*PV[^\n]*_{m.group(1)}\b", text))


def choose_version(pkgdir: Path, arch: str = "amd64", wanted: str | None = None,
                   allow_testing: bool = False, slot: str | None = None,
                   eclass_dirs: list[Path] | None = None) -> tuple[str, Path]:
    pkg = pkgdir.name
    eclass_dirs = eclass_dirs or [pkgdir.parent.parent / "eclass"]
    candidates: list[tuple[str, Path, list[str]]] = []
    for eb in sorted(pkgdir.glob("*.ebuild")):
        ver = ebuild_version(pkg, eb)
        if is_live(ver):
            continue
        text = eb.read_text()
        if slot is not None and ebuild_slot(text, ver, pkg) != slot:
            continue
        kw = [] if unkeyworded_prerelease(text, ver) else (
            keywords(text) or eclass_keywords(inherited(text), eclass_dirs))
        candidates.append((ver, eb, kw))
    if wanted:
        for ver, eb, _ in candidates:
            if ver == wanted:
                return ver, eb
        raise SystemExit(f"error: version {wanted} not found in {pkgdir}")
    stable = [(v, e) for v, e, kw in candidates if arch in kw]
    pool = stable
    if not pool and allow_testing:
        pool = [(v, e) for v, e, kw in candidates if f"~{arch}" in kw]
    if not pool:
        raise SystemExit(
            f"error: no {'stable ' if not allow_testing else ''}{arch} version"
            f"{f' with SLOT {slot}' if slot else ''} in {pkgdir}"
            " (use --version or --allow-testing)")
    pool.sort(key=lambda ve: _cmp_key(ve[0]))
    return pool[-1]


_SLOT_RE = re.compile(r'^\s*SLOT="?([^"\n]*)"?', re.MULTILINE)


def ebuild_slot(text: str, version: str, pn: str = "") -> str | None:
    """Evaluate SLOT for the common forms: literal, ${PV}, ${PV:0:3}, $(ver_cut a-b).

    Returns the main slot (before any "/subslot"), or None if it cannot be
    evaluated statically.
    """
    m = _SLOT_RE.search(text)
    if not m:
        return None
    pv = re.sub(r"-r\d+$", "", version)
    slot = m.group(1).replace("${PV}", pv).replace("${PN}", pn).replace("${PV:0:3}", pv[:3])

    def ver_cut(match):
        a, _, b = match.group(1).partition("-")
        parts = re.split(r"[._-]", pv)
        lo = int(a)
        hi = int(b) if b else lo
        return ".".join(parts[lo - 1:hi])
    if slot.startswith("${_}") and "FFMPEG_" in text:  # ffmpeg and ffmpeg-compat
        slot = slot.replace("${_}", pv.split(".")[0] if pn.endswith("-compat") else "0")
        slot = slot.split("/", 1)[0]
    slot = re.sub(r"\$\{PV:(\d+):(\d+)\}", lambda x: pv[int(x[1]):int(x[1]) + int(x[2])], slot)
    slot = re.sub(r"\$\(ver_cut (\d+(?:-\d+)?)\)", ver_cut, slot)
    slot = slot.split("/", 1)[0]
    return None if "$" in slot else slot


_ECLASS_KW_RE = re.compile(r'^:\s*"\$\{KEYWORDS:=(?P<kw>[^}"]*)\}"', re.MULTILINE)


def eclass_keywords(names: list[str], eclass_dirs: Path | list[Path]) -> list[str]:
    """Default KEYWORDS set by an eclass (acct-user, acct-group do this)."""
    for name in names:
        path = find_eclass(name, eclass_dirs)
        if path is not None:
            m = _ECLASS_KW_RE.search(path.read_text())
            if m:
                return m.group("kw").split()
    return []


def rewrite_keywords(text: str, arch: str = "amd64") -> str:
    if _KEYWORDS_RE.search(text):
        return _KEYWORDS_RE.sub(lambda m: f'{m.group("indent")}KEYWORDS="{arch}"', text, count=1)
    return text


def rewrite_eclass_keywords(text: str, arch: str = "amd64") -> str:
    """acct-group/acct-user set KEYWORDS through an eclass default."""
    return _ECLASS_KW_RE.sub(lambda m: f': "${{KEYWORDS:={arch}}}"', text)


def copy_eclass(src: Path, target: Path) -> None:
    target.write_text(rewrite_eclass_keywords(src.read_text()))
    shutil.copystat(src, target)


_LICENSE_NAME_RE = re.compile(r"[A-Za-z0-9_][A-Za-z0-9+_.-]*")
_LICENSE_RE = re.compile(r'^\s*LICENSE\+?="(?P<lic>[^"]*)"', re.MULTILINE)


def license_names(text: str) -> list[str]:
    """License names used by an ebuild (operators, USE conditionals and
    variable references left out)."""
    names: list[str] = []
    for m in _LICENSE_RE.finditer(text):
        for tok in m.group("lic").split():
            # PMS license names: [A-Za-z0-9_][A-Za-z0-9+_.-]*
            if not _LICENSE_NAME_RE.fullmatch(tok):
                continue
            if tok not in names:
                names.append(tok)
    return names


def copy_licenses(names: list[str], gentoo: Path, repo: Path,
                  masters: list[Path] | None = None) -> tuple[list[str], list[str]]:
    """Copy license texts into repo/licenses; returns (copied, not found).
    Texts are looked up in `gentoo`, then in its masters (overlays)."""
    sources = [gentoo, *(masters or [])]
    for src_repo in sources:
        if (src_repo / ".git").exists() or not (src_repo / "licenses").exists():
            try:
                ensure_present(src_repo, "licenses")
            except SystemExit:
                pass  # overlays often have no licenses/ directory
    (repo / "licenses").mkdir(exist_ok=True)
    copied, missing = [], []
    for name in names:
        dst = repo / "licenses" / name
        if dst.exists():
            continue
        src = next((r / "licenses" / name for r in sources
                    if (r / "licenses" / name).exists()), None)
        if src is not None:
            shutil.copy2(src, dst)
            copied.append(name)
        else:
            missing.append(name)
    return copied, missing


def sync_licenses(gentoo: Path, repo: Path) -> tuple[list[str], list[str]]:
    """Make repo/licenses hold every license used by an ebuild of the repo."""
    names: list[str] = []
    sources = sorted(repo.glob("*/*/*.ebuild")) + sorted(repo.glob("eclass/*.eclass"))
    for path in sources:  # eclasses add licenses too (toolchain, kernel-build)
        for n in license_names(path.read_text()):
            if n not in names:
                names.append(n)
    return copy_licenses(names, gentoo, repo)


LOCAL_MARKER = "yoiCore-linux contributors"


def is_local(path: Path) -> bool:
    """True for files written by yoiCore (never overwritten by an import)."""
    if not path.exists():
        return False
    with path.open() as fh:
        head = "".join(fh.readline() for _ in range(3))
    return LOCAL_MARKER in head


def find_eclass(name: str, eclass_dirs: Path | list[Path]) -> Path | None:
    """First `name`.eclass in the given directories (overlay first, then masters)."""
    dirs = [eclass_dirs] if isinstance(eclass_dirs, Path) else eclass_dirs
    return next((d / f"{name}.eclass" for d in dirs if (d / f"{name}.eclass").exists()), None)


def eclass_closure(names: list[str], eclass_dirs: Path | list[Path]) -> list[str]:
    seen: list[str] = []
    stack = list(names)
    while stack:
        name = stack.pop()
        if name in seen:
            continue
        path = find_eclass(name, eclass_dirs)
        if path is None:
            where = eclass_dirs if isinstance(eclass_dirs, Path) else " or ".join(map(str, eclass_dirs))
            raise SystemExit(f"error: eclass {name} not found in {where}")
        seen.append(name)
        stack.extend(inherited(path.read_text()))
    return sorted(seen)


def repo_label(path: Path) -> str:
    """Name of a source repository for IMPORTS: profiles/repo_name, else the directory."""
    name_file = path / "profiles" / "repo_name"
    if name_file.exists():
        return name_file.read_text().strip() or path.name
    return path.name


# --------------------------------------------------------------------------
# Import
# --------------------------------------------------------------------------

def git(gentoo: Path, *args: str) -> str:
    return subprocess.run(["git", "-C", str(gentoo), *args], check=True,
                          capture_output=True, text=True).stdout.strip()


def ensure_present(gentoo: Path, relpath: str) -> None:
    if (gentoo / relpath).exists():
        return
    if (gentoo / ".git").exists():
        try:
            subprocess.run(["git", "-C", str(gentoo), "sparse-checkout", "add", relpath],
                           check=True, capture_output=True)
        except subprocess.CalledProcessError:
            pass  # not a sparse checkout: the path really is missing
    if not (gentoo / relpath).exists():
        raise SystemExit(f"error: {relpath} not found in {gentoo}")


# PMS version syntax: 1.2.3b_rc1_p2-r1 (no leading "-": that is the separator).
_VERSION_RE = re.compile(r"\d+(\.\d+)*[a-z]?(_(alpha|beta|pre|rc|p)\d*)*(-r\d+)?")


def is_version_of(cpv: str, atom: str) -> bool:
    """True if `cpv` is `atom`-<version>, not a package whose name merely starts
    like `atom` (x11-libs/xcb-util-wm-0.4.2 is not a version of x11-libs/xcb-util)."""
    prefix = f"{atom}-"
    return cpv.startswith(prefix) and _VERSION_RE.fullmatch(cpv[len(prefix):]) is not None


def import_package(atom: str, gentoo: Path, repo: Path, version: str | None = None,
                   allow_testing: bool = False, dry_run: bool = False,
                   slot: str | None = None, masters: list[Path] | None = None) -> dict:
    """Import one version.  With `slot`, ADD the best version of that slot next to
    the versions already present (one version per slot actually required)."""
    if atom.count("/") != 1:
        raise SystemExit(f"error: expected category/package, got {atom!r}")
    ensure_present(gentoo, atom)
    masters = masters or []
    eclass_dirs = [gentoo / "eclass"] + [m / "eclass" for m in masters]
    for m in masters:
        ensure_present(m, "eclass")
    if (gentoo / ".git").exists() or not masters:
        try:
            ensure_present(gentoo, "eclass")
        except SystemExit:
            if not masters:
                raise
    src = gentoo / atom
    ver, ebuild = choose_version(src, wanted=version, allow_testing=allow_testing, slot=slot,
                                 eclass_dirs=eclass_dirs)
    text = ebuild.read_text()
    eclasses = eclass_closure(inherited(text), eclass_dirs)
    try:
        commit = git(gentoo, "rev-parse", "HEAD")
    except (subprocess.CalledProcessError, FileNotFoundError):
        commit = "unknown"
    # Not stable on amd64 upstream (taken with --allow-testing or --version):
    # recorded in IMPORTS, since KEYWORDS is rewritten to "amd64" below.
    testing = "amd64" not in (keywords(text) or eclass_keywords(inherited(text), eclass_dirs))
    result = {"atom": atom, "version": ver, "eclasses": eclasses, "commit": commit,
              "source": repo_label(gentoo), "testing": testing}
    if dry_run:
        return result

    dst = repo / atom
    if dst.exists():
        if any(is_local(e) for e in dst.glob("*.ebuild")):
            raise SystemExit(f"error: {atom} is a yoiCore-maintained fork; refusing to overwrite")
        if slot is None:
            shutil.rmtree(dst)  # one version per package: replace wholesale
    dst.mkdir(parents=True, exist_ok=True)
    (dst / ebuild.name).write_text(rewrite_keywords(text))
    copy_licenses(license_names(text), gentoo, repo, masters)
    if (src / "metadata.xml").exists():
        shutil.copy2(src / "metadata.xml", dst / "metadata.xml")
    if (src / "Manifest").exists():
        old_lines = (dst / "Manifest").read_text().splitlines() if (dst / "Manifest").exists() else []
        new_lines = (src / "Manifest").read_text().splitlines()
        merged = sorted(set(old_lines) | set(new_lines))
        (dst / "Manifest").write_text("".join(l + "\n" for l in merged if l))
    if (src / "files").is_dir():
        shutil.copytree(src / "files", dst / "files", dirs_exist_ok=True)
    (repo / "eclass").mkdir(exist_ok=True)
    kept_local = []
    for name in eclasses:
        target = repo / "eclass" / f"{name}.eclass"
        if is_local(target):
            kept_local.append(name)  # yoiCore's own version wins
            continue
        copy_eclass(find_eclass(name, eclass_dirs), target)
    for name in eclasses:  # eclasses can set LICENSE themselves (qt6-build: FDL-1.3)
        copy_licenses(license_names((repo / "eclass" / f"{name}.eclass").read_text()),
                      gentoo, repo, masters)
    result["kept_local"] = kept_local

    category = atom.split("/")[0]
    cats = repo / "profiles" / "categories"
    existing = cats.read_text().split() if cats.exists() else []
    if category not in existing:
        cats.write_text("\n".join(sorted(existing + [category])) + "\n")

    today = _dt.date.today().isoformat()
    fields = [f"{atom}-{ver}", f"{result['source']}@{commit}", today] + (["testing"] if testing else [])
    line = "\t".join(fields) + "\n"
    imports = repo / "IMPORTS"
    kept = [l for l in (imports.read_text().splitlines(keepends=True) if imports.exists() else [])
            if slot is not None or l.startswith("#") or not is_version_of(l.split("\t")[0], atom)]
    imports.write_text("".join(kept) + line)
    return result


def import_eclasses(names: list[str], gentoo: Path, repo: Path) -> list[str]:
    """Copy eclasses (and everything they inherit) needed by yoiCore's own ebuilds."""
    ensure_present(gentoo, "eclass")
    closure = eclass_closure(names, gentoo / "eclass")
    (repo / "eclass").mkdir(exist_ok=True)
    copied = []
    for name in closure:
        target = repo / "eclass" / f"{name}.eclass"
        if is_local(target):
            continue
        copy_eclass(gentoo / "eclass" / f"{name}.eclass", target)
        copied.append(name)
    return copied


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("atoms", nargs="*", metavar="CATEGORY/PACKAGE")
    ap.add_argument("--eclass", action="append", default=[], metavar="NAME",
                    help="import this eclass and its inherits (repeatable)")
    ap.add_argument("--gentoo", required=True, type=Path,
                    help="path to a (possibly sparse) Gentoo repository checkout")
    ap.add_argument("--repo", type=Path,
                    default=Path(__file__).resolve().parent.parent / "repo" / "yoicore")
    ap.add_argument("--version", help="import this exact version (single atom only)")
    ap.add_argument("--slot", help="add the best version of this SLOT next to existing ones")
    ap.add_argument("--allow-testing", action="store_true",
                    help="fall back to ~amd64 when no stable version exists")
    ap.add_argument("--master", action="append", default=[], type=Path, metavar="DIR",
                    help="master repository of --gentoo when it is an overlay: eclasses "
                         "and licenses missing from the overlay are taken from here")
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--sync-licenses", action="store_true",
                    help="copy the texts of every license used in the repository")
    args = ap.parse_args(argv)
    if args.version and len(args.atoms) != 1:
        ap.error("--version needs exactly one atom")
    if args.sync_licenses:
        copied, missing = sync_licenses(args.gentoo, args.repo)
        print(f"licenses copied: {len(copied)}; not found in Gentoo: {' '.join(missing) or '-'}")
        if not args.atoms and not args.eclass:
            return 1 if missing else 0
    if not args.atoms and not args.eclass:
        ap.error("nothing to import")
    if args.eclass:
        copied = import_eclasses(args.eclass, args.gentoo, args.repo)
        print(f"imported eclasses: {' '.join(copied) or '-'}")
    for atom in args.atoms:
        r = import_package(atom, args.gentoo, args.repo, args.version,
                           args.allow_testing, args.dry_run, slot=args.slot,
                           masters=args.master)
        print(f"{'would import' if args.dry_run else 'imported'} {r['atom']}-{r['version']}"
              f" (eclasses: {' '.join(r['eclasses']) or '-'}) from {r['source']}@{r['commit'][:12]}")
        if r.get("kept_local"):
            print(f"  kept yoiCore eclasses: {' '.join(r['kept_local'])}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
