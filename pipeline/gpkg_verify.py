#!/usr/bin/env python3
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Verify the signatures of GPKG binary packages (roadmap J1.5, J2.7).

Independent of Portage: only tar, hashlib and gpg.  For each package:

  1. the Manifest must be clearsigned by an accepted key;
  2. every other member must be listed in it (DATA name size HASH value ...)
     with the right size and hashes, and every listed file must exist;
  3. metadata.tar.* and image.tar.* must carry a valid detached .sig.

Accepted keys: those in --key FILE (default: the distribution key,
/usr/share/openpgp-keys/yoicore.asc).  --signer FPR restricts further to a
signing (sub)key or primary key fingerprint (repeatable).

Usage: pipeline/gpkg_verify.py [--key FILE] [--signer FPR]... PATH...
       PATH is a .gpkg.tar file or a directory searched recursively.
Exit:  0 all valid, 1 at least one invalid, 2 usage error.
"""

from __future__ import annotations

import argparse
import hashlib
import subprocess
import sys
import tarfile
import tempfile
from pathlib import Path

DEFAULT_KEY = Path("/usr/share/openpgp-keys/yoicore.asc")
_HASHES = {"BLAKE2B": hashlib.blake2b, "SHA512": hashlib.sha512, "SHA256": hashlib.sha256}
_SIGNED_PREFIXES = ("metadata.tar", "image.tar")


class Invalid(Exception):
    pass


class Keyring:
    """A throwaway GnuPG home holding only the accepted public keys."""

    def __init__(self, keyfiles: list[Path], signers: list[str]):
        self._dir = tempfile.TemporaryDirectory(prefix="gpkg-verify-")
        self.home = self._dir.name
        for k in keyfiles:
            r = self._gpg(["--import", str(k)])
            if r.returncode != 0:
                raise SystemExit(f"error: cannot import {k}: {r.stderr.strip()}")
        self.signers = {s.upper().replace(" ", "") for s in signers}

    def _gpg(self, args: list[str], data: bytes | None = None) -> subprocess.CompletedProcess:
        return subprocess.run(["gpg", "--homedir", self.home, "--batch", "--no-tty",
                               "--no-auto-check-trustdb", *args],
                              input=data, capture_output=True)

    def _check_status(self, status: str, what: str) -> None:
        valid = [l.split() for l in status.splitlines() if l.startswith("[GNUPG:] VALIDSIG ")]
        if not valid or "[GNUPG:] BADSIG" in status or "[GNUPG:] ERRSIG" in status:
            raise Invalid(f"{what}: bad or missing signature")
        fpr, primary = valid[0][2], valid[0][-1]
        if self.signers and not ({fpr, primary} & self.signers):
            raise Invalid(f"{what}: signed by {fpr}, not an accepted signer")

    def clearsigned(self, data: bytes, what: str) -> bytes:
        with tempfile.TemporaryDirectory() as t:
            out = Path(t) / "out"
            r = self._gpg(["--status-fd", "2", "--output", str(out), "--decrypt"], data)
            self._check_status(r.stderr.decode(errors="replace"), what)
            return out.read_bytes()

    def detached(self, data: bytes, sig: bytes, what: str) -> None:
        with tempfile.TemporaryDirectory() as t:
            s = Path(t) / "sig"
            s.write_bytes(sig)
            r = self._gpg(["--status-fd", "2", "--verify", str(s), "-"], data)
            self._check_status(r.stderr.decode(errors="replace"), what)


def parse_manifest(text: str) -> dict[str, tuple[int, dict[str, str]]]:
    entries: dict[str, tuple[int, dict[str, str]]] = {}
    for line in text.splitlines():
        f = line.split()
        if not f:
            continue
        if f[0] != "DATA" or len(f) < 5 or len(f) % 2 == 0:
            raise Invalid(f"Manifest: malformed line: {line[:60]}")
        if f[1] in entries:
            raise Invalid(f"Manifest: duplicate entry {f[1]}")
        hashes = dict(zip(f[3::2], f[4::2]))
        entries[f[1]] = (int(f[2]), hashes)
    return entries


def verify(path: Path, keyring: Keyring) -> None:
    try:
        tar = tarfile.open(path, "r:")
    except (tarfile.TarError, OSError) as e:
        raise Invalid(f"not a GPKG tar: {e}") from e
    with tar:
        members = {Path(m.name).name: m for m in tar.getmembers() if m.isfile()}

        def read(name: str) -> bytes:
            f = tar.extractfile(members[name])
            assert f is not None
            return f.read()

        if "Manifest" not in members:
            raise Invalid("no Manifest")
        manifest = parse_manifest(keyring.clearsigned(read("Manifest"), "Manifest")
                                  .decode("utf-8", "replace"))
        for name, m in members.items():
            if name == "Manifest":
                continue
            if name not in manifest:
                raise Invalid(f"{name}: not listed in the Manifest")
            size, hashes = manifest[name]
            if m.size != size:
                raise Invalid(f"{name}: size {m.size}, Manifest says {size}")
            data = read(name)
            known = [h for h in hashes if h in _HASHES]
            if not known:
                raise Invalid(f"{name}: no supported hash in the Manifest")
            for h in known:
                if _HASHES[h](data).hexdigest() != hashes[h]:
                    raise Invalid(f"{name}: {h} mismatch")
            if name.startswith(_SIGNED_PREFIXES) and not name.endswith(".sig"):
                if f"{name}.sig" not in members:
                    raise Invalid(f"{name}: no detached signature")
                keyring.detached(data, read(f"{name}.sig"), name)
        missing = set(manifest) - set(members)
        if missing:
            raise Invalid(f"listed in the Manifest but absent: {', '.join(sorted(missing))}")


def find_packages(paths: list[Path]) -> list[Path]:
    found: list[Path] = []
    for p in paths:
        found += sorted(p.rglob("*.gpkg.tar")) if p.is_dir() else [p]
    return found


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("paths", nargs="+", type=Path, metavar="PATH")
    ap.add_argument("--key", action="append", type=Path, metavar="FILE",
                    help=f"accepted public key(s) (default: {DEFAULT_KEY})")
    ap.add_argument("--signer", action="append", default=[], metavar="FPR",
                    help="accept only this (sub)key or primary fingerprint")
    ap.add_argument("-q", "--quiet", action="store_true", help="print failures and the summary only")
    args = ap.parse_args(argv)

    packages = find_packages(args.paths)
    if not packages:
        print("error: no .gpkg.tar found", file=sys.stderr)
        return 2
    keyring = Keyring(args.key or [DEFAULT_KEY], args.signer)
    bad = 0
    for pkg in packages:
        try:
            verify(pkg, keyring)
            if not args.quiet:
                print(f"OK    {pkg}")
        except Invalid as e:
            bad += 1
            print(f"FAIL  {pkg}: {e}")
    print(f"{len(packages) - bad}/{len(packages)} packages valid")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
