# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Answers file (TOML) -> InstallPlan, for unattended installs and tests.

Example (see installer/examples/answers.toml):

    [disk]
    device = "/dev/vda"
    filesystem = "btrfs"       # btrfs | ext4
    encryption_password = ""   # empty or absent: not encrypted
    mode = "erase"             # erase | free-space (keep the other partitions; UEFI only)
                               # | manual (partitions made before)
    keep = []                  # manual: not formatted, of "/boot/efi" and "/home"
    [disk.partitions]          # manual: the others are left alone
    "/" = "/dev/vda3"          # /, /boot, /boot/efi, /home, swap

    [boot]
    firmware = "auto"          # auto | uefi | bios
    bootloader = "grub"
    kernel_cmdline = ""        # e.g. "console=tty0 console=ttyS0,115200"

    [system]
    hostname = "yoicore"
    timezone = "UTC"
    locale = "en_US.UTF-8"
    keymap = "us"

    [user]
    name = "tester"
    password_hash = "$6$..."   # or: password = "..."
    ssh_authorized_keys = []   # public keys; non-empty enables sshd

    [root]
    password_hash = ""         # empty or absent: root stays locked

    [desktop]
    name = "none"              # none, or from the yoiCore binhost (needs Internet):
                               # advina gnome kde xfce cinnamon mate lxqt cosmic
                               # hyprland niri sway labwc i3 openbox

    [source]
    rootfs = "/run/yoicore/yoicore-rootfs.squashfs"
"""

from __future__ import annotations

import os
import tomllib
from dataclasses import replace
from pathlib import Path
from typing import Callable

from yoi_installer.disks import FreeSpace, Manual, firmware_mode, free_space, read_manual
from yoi_installer.plan import InstallPlan, PlanError, User

_ALLOWED = {
    "disk": {"device", "filesystem", "encryption_password", "mode", "partitions", "keep"},
    "boot": {"firmware", "bootloader", "kernel_cmdline"},
    "system": {"hostname", "timezone", "locale", "keymap"},
    "user": {"name", "password", "password_hash", "sudo", "ssh_authorized_keys"},
    "root": {"password_hash"},
    "source": {"rootfs"},
    "install": {"target"},
    "desktop": {"name"},
}


def plan_from_dict(data: dict, detect_firmware: Callable[[], str] = firmware_mode,
                   find_free: Callable[[str], FreeSpace | str] = free_space,
                   find_parts: Callable[[str], Manual] = read_manual) -> InstallPlan:
    for section, values in data.items():
        if section not in _ALLOWED:
            raise PlanError(f"unknown section [{section}] in answers file")
        if not isinstance(values, dict):
            raise PlanError(f"[{section}] must be a table")
        unknown = set(values) - _ALLOWED[section]
        if unknown:
            raise PlanError(f"unknown key(s) in [{section}]: {', '.join(sorted(unknown))}")

    disk = data.get("disk", {})
    if "device" not in disk:
        raise PlanError("[disk] device is required")
    if disk.get("mode", "erase") not in ("erase", "free-space", "manual"):
        raise PlanError(f"[disk] mode must be erase, free-space or manual, got {disk['mode']!r}")
    # /dev/disk/by-id/...: the names of the partitions come from the kernel's name.
    device = os.path.realpath(disk["device"])
    boot = data.get("boot", {})
    firmware = boot.get("firmware", "auto")
    if firmware == "auto":
        firmware = detect_firmware()
    system = data.get("system", {})
    u = data.get("user")
    if not u or "name" not in u:
        raise PlanError("[user] name is required")
    user = User(name=u["name"], password=u.get("password"),
                password_hash=u.get("password_hash"), sudo=bool(u.get("sudo", True)))

    kwargs = dict(
        disk=device,
        filesystem=disk.get("filesystem", "btrfs"),
        encryption_password=disk.get("encryption_password") or None,
        firmware=firmware,
        bootloader=boot.get("bootloader", "grub"),
        kernel_cmdline=boot.get("kernel_cmdline", ""),
        ssh_authorized_keys=tuple(u.get("ssh_authorized_keys", ())),
        hostname=system.get("hostname", "yoicore"),
        timezone=system.get("timezone", "UTC"),
        locale=system.get("locale", "en_US.UTF-8"),
        keymap=system.get("keymap", "us"),
        user=user,
        root_password_hash=data.get("root", {}).get("password_hash") or None,
        desktop=data.get("desktop", {}).get("name", "none"),
    )
    if "rootfs" in data.get("source", {}):
        kwargs["rootfs"] = Path(data["source"]["rootfs"])
    if "target" in data.get("install", {}):
        kwargs["target"] = Path(data["install"]["target"])
    if disk.get("mode") == "free-space":
        kwargs["free"] = find_free(device)
        if isinstance(kwargs["free"], str):
            raise PlanError(f"{device}: {kwargs['free']}")
    if disk.get("mode") == "manual":
        uses = disk.get("partitions", {})
        if not isinstance(uses, dict) or not all(isinstance(v, str) for v in uses.values()):
            raise PlanError("[disk.partitions] must be a table of mount points and partitions")
        kwargs["manual"] = replace(find_parts(device), keep=frozenset(disk.get("keep", ())),
                                   uses={k: os.path.realpath(v) for k, v in uses.items()})
    elif "partitions" in disk or "keep" in disk:
        raise PlanError('[disk] partitions and keep need mode = "manual"')
    return InstallPlan(**kwargs).validate()


def load(path: Path, detect_firmware: Callable[[], str] = firmware_mode) -> InstallPlan:
    try:
        data = tomllib.loads(Path(path).read_text())
    except tomllib.TOMLDecodeError as exc:
        raise PlanError(f"{path}: invalid TOML: {exc}") from exc
    return plan_from_dict(data, detect_firmware)
