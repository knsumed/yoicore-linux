# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Block devices: discovery (lsblk) and partition naming."""

from __future__ import annotations

import json
import re
import subprocess
from dataclasses import dataclass
from pathlib import Path

MIN_DISK_BYTES = 16 * 1024**3   # a console install needs well under this

# GPT partition type GUIDs (Discoverable Partitions Specification)
GUID_BIOS_BOOT = "21686148-6449-6E6F-744E-656564454649"
GUID_ESP = "C12A7328-F81F-11D2-BA4B-00A0C93EC93B"
GUID_BOOT = "BC13C2FF-59E6-4262-A352-B275FD6F7172"
GUID_ROOT_X86_64 = "4F68BCE3-E8CD-4DB1-96E7-FBCAF984B709"


@dataclass(frozen=True)
class Disk:
    path: str
    size: int
    model: str
    removable: bool

    @property
    def size_gib(self) -> float:
        return self.size / 1024**3

    def label(self) -> str:
        rm = ", removable" if self.removable else ""
        return f"{self.size_gib:.1f} GiB  {self.model or 'unknown model'}{rm}"


def parse_lsblk(text: str, min_bytes: int = MIN_DISK_BYTES, medium: tuple[str, ...] = ()) -> list[Disk]:
    """Disks usable as install targets from `lsblk --json --bytes ...` output.
    medium: disks that hold the live system, never a target."""
    data = json.loads(text)
    disks = []
    for dev in data.get("blockdevices", []):
        if dev.get("type") != "disk" or _truthy(dev.get("ro")):
            continue
        size = int(dev.get("size") or 0)
        if size < min_bytes:
            continue
        name = dev["name"]
        path = name if name.startswith("/dev/") else f"/dev/{name}"
        if path in medium:
            continue
        disks.append(Disk(path, size, (dev.get("model") or "").strip(), _truthy(dev.get("rm"))))
    return disks


def _truthy(v) -> bool:
    return v in (True, 1, "1", "true")


def medium_disks() -> tuple[str, ...]:
    """The disk the live system runs from (dmsquash-live mounts it)."""
    def out(*argv):
        return subprocess.run(argv, capture_output=True, text=True).stdout.split()
    source = out("findmnt", "--noheadings", "--output", "SOURCE", "/run/initramfs/live")
    return tuple(out("lsblk", "--inverse", "--noheadings", "--list", "--paths", "--output", "NAME",
                     source[0])) if source else ()


def list_disks() -> list[Disk]:
    out = subprocess.run(
        ["lsblk", "--json", "--bytes", "--nodeps", "--output", "NAME,SIZE,TYPE,MODEL,RM,RO"],
        check=True, capture_output=True, text=True).stdout
    return parse_lsblk(out, medium=medium_disks())


def partition(disk: str, number: int) -> str:
    """/dev/sda + 1 -> /dev/sda1; /dev/nvme0n1 + 1 -> /dev/nvme0n1p1."""
    if re.search(r"\d$", disk):
        return f"{disk}p{number}"
    return f"{disk}{number}"


def sfdisk_script(own_boot: bool = False) -> str:
    """GPT layout that boots with both BIOS (bios_grub) and UEFI (ESP).  GRUB cannot read
    /boot on an encrypted disk, and going back to an earlier btrfs system changes /boot apart
    from the rest: there it is a partition."""
    return (
        "label: gpt\n"
        f'size=1MiB, type={GUID_BIOS_BOOT}, name="bios-boot"\n'
        f'size=512MiB, type={GUID_ESP}, name="esp"\n'
        + (f'size=1GiB, type={GUID_BOOT}, name="boot"\n' if own_boot else "") +
        f'type={GUID_ROOT_X86_64}, name="yoicore-root"\n'
    )


def firmware_mode(sys_root: Path = Path("/")) -> str:
    return "uefi" if (sys_root / "sys/firmware/efi").exists() else "bios"


def network_status(sys_root: Path = Path("/")) -> str:
    """'connected (eth0)' when a default route exists, 'connecting (eth0)...' when a
    cable or Wi-Fi is up but has no address yet, else 'offline'."""
    try:
        routes = [line.split() for line in (sys_root / "proc/net/route").read_text().splitlines()[1:]]
    except OSError:
        routes = []
    routed = {r[0] for r in routes if r[1] == r[7] == "00000000"}
    up = []
    net = sys_root / "sys/class/net"
    if net.is_dir():
        for iface in sorted(net.iterdir()):
            try:
                state = (iface / "operstate").read_text().strip()
            except OSError:
                continue
            if iface.name != "lo" and state == "up":
                up.append(iface.name)
    if routed:
        return f"connected ({', '.join(sorted(routed))})"
    return f"connecting ({', '.join(up)})..." if up else "offline"
