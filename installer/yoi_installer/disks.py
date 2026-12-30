# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Block devices: discovery (lsblk) and partition naming."""

from __future__ import annotations

import hashlib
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


@dataclass(frozen=True)
class FreeSpace:
    """The largest unused region of a disk that holds another system (C108)."""
    start: int                  # both in sectors, on 1 MiB boundaries
    size: int
    sector: int                 # bytes: 512 or 4096
    table: str                  # SHA-256 of `sfdisk --json`: to see whether it changed since
    kept: tuple[str, ...]       # the partitions of the other system, to show them
    esps: tuple[str, ...]       # its EFI system partitions

    @property
    def size_gib(self) -> float:
        return self.size * self.sector / 1024**3

    def sfdisk_script(self, uuids: tuple[str, str, str], own_boot: bool = False) -> str:
        """Lines for `sfdisk --append`: the layout of the whole disk without the BIOS partition."""
        mib = 1024**2 // self.sector
        lines, start, end = [], self.start, self.start + self.size
        for uuid, name, guid, size in zip(uuids, ("esp", "boot", "yoicore-root"),
                                          (GUID_ESP, GUID_BOOT, GUID_ROOT_X86_64), (512 * mib, 1024 * mib, 0)):
            if name == "boot" and not own_boot:
                continue
            size = size or end - start
            lines.append(f'start={start}, size={size}, type={guid}, uuid={uuid}, name="{name}"\n')
            start += size
        return "".join(lines)


def parse_free_space(text: bytes) -> FreeSpace | str:
    """From the output of `sfdisk --json`; a string says why nothing can be installed there."""
    table = json.loads(text)["partitiontable"]
    if table["label"] != "gpt":
        return "The disk has no GPT partition table: a system that starts in BIOS mode cannot be kept."
    parts = sorted(table.get("partitions", []), key=lambda p: p["start"])
    esps = tuple(p["node"] for p in parts if p["type"].upper() == GUID_ESP)
    if not esps:
        return "The disk has no EFI system partition: no system on it starts in UEFI mode."
    sector = table["sectorsize"]
    mib = 1024**2 // sector
    start = size = 0
    used = table["firstlba"]        # the first sector after the partitions seen so far
    for begin, end in [(p["start"], p["start"] + p["size"]) for p in parts] + [(table["lastlba"] + 1, 0)]:
        first, last = -(-used // mib) * mib, begin // mib * mib
        if last - first > size:
            start, size = first, last - first
        used = max(used, end)
    if size * sector < MIN_DISK_BYTES:
        # Left by a power cut, or a working yoiCore: only the user can tell.
        ours = [f"{p['node']} ({p['size'] * sector / 1024**3:.0f} GiB)"      # Windows shows only the size
                for p in parts if p.get("name") == "yoicore-root"]
        if ours:
            return (f"An earlier yoiCore installation, perhaps unfinished, holds the space: {', '.join(ours)}. "
                    "To install again there, delete this partition first (its files are lost).")
        return (f"The largest free space is {size * sector / 1024**3:.1f} GiB, {MIN_DISK_BYTES // 1024**3} GiB "
                "are needed. In Windows, turn off fast startup, then make room: Disk Management > Shrink Volume.")
    return FreeSpace(start, size, sector, hashlib.sha256(text).hexdigest(), tuple(
        f"{p['node']} {p.get('name') or 'without a name'} ({p['size'] * sector / 1024**2:.0f} MiB)" for p in parts), esps)


def free_space(disk: str) -> FreeSpace | str:
    if firmware_mode() != "uefi":
        return "This computer was started in BIOS mode: start the installation medium in UEFI mode."
    table = subprocess.run(["sfdisk", "--json", disk], capture_output=True)
    if table.returncode:
        return "The disk has no partitions that can be read."
    return parse_free_space(table.stdout)


def firmware_mode(sys_root: Path = Path("/")) -> str:
    return "uefi" if (sys_root / "sys/firmware/efi").exists() else "bios"


def nvidia_card(sys_root: Path = Path("/")) -> bool:
    """Whether a graphics card (PCI class 03) of NVIDIA is in this computer."""
    return any((d / "vendor").read_text().strip() == "0x10de" and (d / "class").read_text().startswith("0x03")
               for d in (sys_root / "sys/bus/pci/devices").glob("*"))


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
