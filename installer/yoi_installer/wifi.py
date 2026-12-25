# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Wi-Fi during the installation, through iwd's `iwctl` (live medium, C69)."""

from __future__ import annotations

import re
import subprocess
import time
from pathlib import Path

_ANSI = re.compile(r"\x1b\[[0-9;]*[A-Za-z]")
_NETWORK = re.compile(r"^\s*(?:>\s+)?(\S.*?)\s{2,}(open|psk|8021x|wep)\s+\**\s*$")


def adapter(sys_root: Path = Path("/")) -> str | None:
    """The first Wi-Fi interface, e.g. "wlan0"."""
    found = sorted(p.parent.name for p in (sys_root / "sys/class/net").glob("*/phy80211"))
    return found[0] if found else None


def _iwctl(*args: str) -> tuple[bool, str]:
    try:
        p = subprocess.run(["iwctl", *args], capture_output=True, text=True, timeout=60,
                           stdin=subprocess.DEVNULL)
    except (OSError, subprocess.TimeoutExpired) as exc:
        return False, type(exc).__name__
    return p.returncode == 0, _ANSI.sub("", p.stdout + p.stderr)


def parse_networks(text: str) -> list[tuple[str, str]]:
    """(name, security) of `iwctl station IFACE get-networks`, strongest first."""
    found = (_NETWORK.match(line) for line in _ANSI.sub("", text).splitlines())
    return [m.groups() for m in found if m]


def scan(iface: str, wait: float = 4) -> list[tuple[str, str]]:
    # A laptop can start with its Wi-Fi switched off by software.
    try:
        subprocess.run(["rfkill", "unblock", "wifi"], capture_output=True)
    except OSError:
        pass
    _iwctl("device", iface, "set-property", "Powered", "on")
    for _ in range(2):
        _iwctl("station", iface, "scan")
        time.sleep(wait)
        networks = parse_networks(_iwctl("station", iface, "get-networks")[1])
        if networks:
            break
    return networks


def connect(iface: str, ssid: str, password: str | None) -> bool:
    secret = ("--passphrase", password) if password else ()
    if not _iwctl(*secret, "station", iface, "connect", ssid)[0]:
        return False
    return bool(re.search(r"State\s+connected\b", _iwctl("station", iface, "show")[1]))
