# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Wi-Fi during the installation, through iwd's `iwctl` (live medium, C69)."""

from __future__ import annotations

import re
import subprocess
import time
from pathlib import Path
from typing import Callable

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


def scan(iface: str, again: bool = False, wait: float = 10) -> list[tuple[str, str]]:
    """iwd looks for networks by itself from the start: usually the list is there at once."""
    # A laptop can start with its Wi-Fi switched off by software.
    try:
        subprocess.run(["rfkill", "unblock", "wifi"], capture_output=True)
    except OSError:
        pass
    # Seen once in twenty starts: iwd misses a card that the kernel has.
    if "not found" in _iwctl("device", iface, "show")[1]:
        subprocess.run(["rc-service", "iwd", "restart"], capture_output=True)
        time.sleep(3)
    _iwctl("device", iface, "set-property", "Powered", "on")
    end = time.monotonic() + wait
    if again:
        _iwctl("station", iface, "scan")
    while True:
        busy = re.search(r"Scanning\s+yes\b", _iwctl("station", iface, "show")[1])
        networks = parse_networks(_iwctl("station", iface, "get-networks")[1])
        if (networks and not busy) or time.monotonic() >= end:
            return networks
        if not busy:
            _iwctl("station", iface, "scan")
        time.sleep(0.3)


def connect(iface: str, ssid: str, password: str | None) -> bool:
    secret = ("--passphrase", password) if password else ()
    if password:    # iwd would use the saved one, and a wrong one typed now would go to the new system
        _iwctl("known-networks", ssid, "forget")
    # iwd refuses "connect" for a hidden name and "connect-hidden" for a visible one.
    if not any(_iwctl(*secret, "station", iface, verb, ssid)[0]
               for verb in ("connect", "connect-hidden")):
        return False
    return bool(re.search(r"State\s+connected\b", _iwctl("station", iface, "show")[1]))


def wait_online(status: Callable[[], str], wait: float = 20) -> bool:
    """The address comes a little after the connection."""
    end = time.monotonic() + wait
    while not status().startswith("connected"):
        if time.monotonic() >= end:
            return False
        time.sleep(0.3)
    return True
