#!/usr/bin/env python3
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Find installed packages whose Python modules or programs do not start.

Imports each top-level Python module of a package, and runs each of its
programs in /usr/bin with --version and --help: no terminal, a time limit, and,
when started as root, as user "nobody" without network.  Only a real breakage
counts (missing library, module or interpreter, crash), not the exit status.
Run it inside the system under test, best a container with only the package and
its dependencies: what another package brings hides a missing dependency.

Usage: smoke_test.py CATEGORY/PACKAGE...
Prints "package FAIL|warn module|program: message", one per line, then the
totals; "warn" is a Python traceback of another kind.  Exit status 1 if there is a FAIL.
"""
import errno
import os
import re
import signal
import subprocess
import sys
import tempfile
from pathlib import Path

VDB = Path("/var/db/pkg")
VERSION = r"-\d[\w.]*(?:-r\d+)?$"
SITE = re.compile(r"/usr/lib(?:64)?/python3\.\d+/site-packages/(.+)$")
MODULE = re.compile(r"(\w+)(?:\.py|(?:\.abi3|\.cpython-\w[\w-]*)?\.so)$")
NOT_MODULES = re.compile(r"tests?|testing|test_.*|.*tests|docs?|examples?|conftest|setup|__main__")
BROKEN = re.compile(
    r"symbol lookup error|error while loading shared libraries|cannot open shared object file"
    r"|undefined symbol|version `[^']+' not found"
    r"|ModuleNotFoundError|ImportError|No module named|SyntaxError|AttributeError: module|PackageNotFoundError"
    r"|DistributionNotFound|Can't locate \S+ in @INC|Can't locate loadable object|cannot load such file"
    r"|module '[^']+' not found:|bad interpreter|[^\n]*: command not found|Could not find or load main class"
)
NO_SCREEN = re.compile(r"(?i)without a display|no display|(?:can't|cannot|could not|couldn't|unable to|failed to)[^\n]* (?:display|x server)\b")
CRASHES = {signal.SIGSEGV, signal.SIGILL, signal.SIGABRT, signal.SIGBUS, signal.SIGFPE}


def modules(files: list[str]) -> list[str]:
    """Importable names nearest to site-packages: a package, or the members of a namespace."""
    inside = [m[1] for f in files if (m := SITE.match(f))]
    packages = {f.rsplit("/", 1)[0] for f in inside if re.search(r"/__init__\.(py|\S*so)$", f)}
    found = set()
    for path in inside:
        parts = path.split("/")
        parents = ["/".join(parts[:i]) for i in range(1, len(parts))]
        name = next((p for p in parents if p in packages), None)
        if not name and (match := MODULE.match(parts[-1])):
            name = "/".join([*parts[:-1], match[1]])
        if name and all(p.isidentifier() for p in name.split("/")) and not any(map(NOT_MODULES.fullmatch, name.split("/"))):
            found.add(name.replace("/", "."))
    return sorted(found)


def programs(files: list[str]) -> list[str]:
    return sorted(f for f in files if re.fullmatch(r"(/usr)?/bin/[^/]+", f) and os.access(f, os.X_OK))


def verdict(status: int, output: str, is_import: bool = False) -> tuple[str, str] | None:
    """What the end of a process says: ("FAIL" or "warn", message), None if all is well."""
    crash = -status if status < 0 else status - 128
    if crash in CRASHES:
        if NO_SCREEN.search(output):
            return None
        return "FAIL", signal.Signals(crash).name
    # An optional import that a program reports and survives is no breakage.
    if status and (lines := [line for line in output.split("\n") if BROKEN.search(line)]):
        return "FAIL", lines[-1].strip()[:300]
    if status and (is_import or "Traceback (most recent call last)" in output):
        return "warn", (output.strip().split("\n")[-1])[:300]
    return None


def run(command: list[str], limit: int, home: str) -> tuple[int, str]:
    env = {**os.environ, "HOME": home, "TMPDIR": home, "LANG": "C.UTF-8", "TERM": "dumb"}
    env.update(XDG_RUNTIME_DIR=home, QT_QPA_PLATFORM="offscreen")  # without a screen, Qt aborts
    user = {"user": 65534, "group": 65534, "extra_groups": []} if os.getuid() == 0 else {}
    with tempfile.TemporaryFile() as out:
        try:
            process = subprocess.Popen(command, stdin=subprocess.DEVNULL, stdout=out, stderr=out, cwd=home, env=env,
                                       start_new_session=True, **user)
        except PermissionError:  # not for this user
            return 0, ""
        except OSError as error:
            if error.errno == errno.ENOEXEC:  # a script without "#!", for the shell
                return 0, ""
            return 127, f"bad interpreter: {error}"
        try:
            status = process.wait(limit)
        except subprocess.TimeoutExpired:
            status = 0  # it stays up
        try:
            os.killpg(process.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
        process.wait()
        out.seek(0)
        return status, out.read(1 << 20).decode(errors="replace")


def installed(package: str) -> list[str]:
    category, name = package.split("/")
    files = []
    for entry in (VDB / category).glob(name + "-*"):
        if re.sub(VERSION, "", entry.name) == name:
            for line in (entry / "CONTENTS").read_text(errors="replace").splitlines():
                kind, _, rest = line.partition(" ")
                if kind == "obj":
                    files.append(rest.rsplit(" ", 2)[0])
                elif kind == "sym":
                    files.append(rest.split(" -> ")[0])
    return files


def main() -> int:
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    if os.getuid() == 0:
        os.unshare(os.CLONE_NEWNET)
    packages = failed = tested = 0
    for package in sys.argv[1:]:
        files, bad = installed(package), False
        if not files:
            print(package, "warn : not installed, or no files")
            continue
        packages += 1
        tests = [(m, ["python3", "-c", f"import {m}"], 60) for m in modules(files)]
        tests += [(p, [p, option], 5) for p in programs(files) for option in ("--version", "--help")]
        for name, command, limit in tests:
            tested += 1
            with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as home:
                os.chmod(home, 0o777)
                result = verdict(*run(command, limit, home), is_import=command[0] == "python3")
            if result:
                bad |= result[0] == "FAIL"
                print(package, result[0], f"{name}{'' if command[0] == 'python3' else ' ' + command[-1]}: {result[1]}", flush=True)
        failed += bad
    print(f"{packages} packages, {tested} tests, {failed} packages failed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
