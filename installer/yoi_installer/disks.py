# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Block devices: discovery (lsblk) and partition naming."""

from __future__ import annotations

import hashlib
import json
import re
import subprocess
from dataclasses import dataclass, field
from pathlib import Path
from typing import Callable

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


@dataclass(frozen=True)
class Partition:
    node: str
    uuid: str
    type: str                   # GUID (GPT) or hexadecimal number (MBR)
    start: int                  # both in bytes
    size: int
    name: str = ""
    fstype: str = ""            # what is on it now, as blkid names it

    @property
    def is_esp(self) -> bool:
        return self.type.upper() in (GUID_ESP, "EF")

    def label(self) -> str:
        size = f"{self.size / 1024**3:.1f}G" if self.size >= 1024**3 else f"{self.size // 1024**2}M"
        return f"{self.node.removeprefix('/dev/')} {size}"


@dataclass(frozen=True)
class Manual:
    """The partitions the user made, and what each one is for (C156)."""
    table: str                  # SHA-256 of `sfdisk --json`, as in FreeSpace
    label: str                  # gpt, dos, or empty: no table yet
    parts: tuple[Partition, ...]
    uses: dict[str, str] = field(default_factory=dict)      # one of MOUNTS -> node
    keep: frozenset[str] = frozenset()                      # the MOUNTS that are not formatted

    def part(self, mount: str) -> Partition | None:
        return next((p for p in self.parts if p.node == self.uses.get(mount)), None)

    def formatted(self) -> dict[str, str]:
        return {m: self.uses[m] for m in MOUNTS if m in self.uses and m not in self.keep}

    def problem(self, firmware: str, need_boot: str) -> str:
        """Why yoiCore cannot be installed there, or nothing.  need_boot: why /boot must be apart."""
        nodes = list(self.uses.values())
        if unknown := set(self.uses) - set(MOUNTS):
            return f"partitions: {sorted(unknown)[0]} is not one of {', '.join(MOUNTS)}"
        if missing := set(nodes) - {p.node for p in self.parts}:
            return f"{sorted(missing)[0]} is not a partition of this disk"
        if len(set(nodes)) < len(nodes):
            return "a partition can only have one use"
        if "/" not in self.uses:
            return "choose a partition for / (the system)"
        if firmware == "uefi" and "/boot/efi" not in self.uses:
            return "UEFI needs a partition for /boot/efi (512 MiB, type EFI System)"
        if need_boot and "/boot" not in self.uses:
            return f"{need_boot} needs a partition of its own for /boot (1 GiB)"
        for mount in self.uses:
            if self.part(mount).size < MIN_SIZES.get(mount, 0):
                return f"{self.uses[mount]} is too small for {mount}: {MIN_SIZES[mount] // 1024**2} MiB are needed"
        for mount in self.keep:
            if mount not in self.uses or self.part(mount).fstype not in KEEP.get(mount, ()):
                return f"{mount} cannot be kept without formatting it"
        if firmware == "uefi" and not self.part("/boot/efi").is_esp:
            return f"{self.uses['/boot/efi']} must have the type EFI System (Type, in cfdisk)"
        if firmware == "bios" and self.label == "gpt" and not any(p.type.upper() == GUID_BIOS_BOOT for p in self.parts):
            return "in BIOS mode GRUB needs a partition of 1 MiB with the type BIOS boot (no use to choose)"
        if firmware == "bios" and self.label == "dos" and min(p.start for p in self.parts) < 1024**2:
            return "in BIOS mode GRUB needs 1 MiB free before the first partition"
        return ""


MOUNTS = ("/", "/boot", "/boot/efi", "/home", "swap")
MIN_SIZES = {"/": 14 * 1024**3, "/boot": 500 * 1024**2, "/boot/efi": 64 * 1024**2}
# What can stay as it is, on these file systems.
KEEP = {"/boot/efi": ("vfat",), "/home": ("ext4", "btrfs")}


def parse_manual(text: bytes, fstype: Callable[[str], str]) -> Manual:
    """From the output of `sfdisk --json`, empty for a disk without a table."""
    digest = hashlib.sha256(text).hexdigest()
    if not text:
        return Manual(digest, "", ())
    table = json.loads(text)["partitiontable"]
    sector = table.get("sectorsize", 512)
    return Manual(digest, table["label"], tuple(
        Partition(p["node"], p.get("uuid", ""), p["type"], p["start"] * sector, p["size"] * sector,
                  p.get("name", ""), fstype(p["node"]))
        for p in table.get("partitions", []) if p["type"].lower() not in ("5", "f", "85")))    # extended


def read_manual(disk: str) -> Manual:
    def fstype(node):
        return subprocess.run(["blkid", "--probe", "--match-tag", "TYPE", "--output", "value", node],
                              capture_output=True, text=True).stdout.strip()
    return parse_manual(subprocess.run(["sfdisk", "--json", disk], capture_output=True).stdout, fstype)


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
