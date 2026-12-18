# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""InstallPlan: everything the installer will do, validated before any write."""

from __future__ import annotations

import re
from dataclasses import dataclass, field
from pathlib import Path

FILESYSTEMS = ("ext4", "btrfs")
FIRMWARES = ("uefi", "bios")
BOOTLOADERS = ("grub",)
DEFAULT_GROUPS = ("wheel", "audio", "video", "users")

_HOSTNAME_RE = re.compile(r"^(?!-)[a-z0-9-]{1,63}(?<!-)$")
_USERNAME_RE = re.compile(r"^[a-z_][a-z0-9_-]{0,31}$")
_RESERVED_USERS = {"root", "bin", "daemon", "adm", "lp", "sync", "shutdown", "halt",
                   "mail", "news", "uucp", "operator", "portage", "nobody", "sshd"}
_HASH_RE = re.compile(r"^\$(6|y|7|2b)\$")


class PlanError(ValueError):
    """The plan is incomplete or invalid; nothing has been written."""


@dataclass
class User:
    name: str
    password: str | None = None        # plaintext (interactive), never logged
    password_hash: str | None = None   # crypt(3) hash (answers file)
    sudo: bool = True
    groups: tuple[str, ...] = DEFAULT_GROUPS

    def validate(self) -> None:
        if not _USERNAME_RE.match(self.name) or self.name in _RESERVED_USERS:
            raise PlanError(f"invalid user name: {self.name!r}")
        if bool(self.password) == bool(self.password_hash):
            raise PlanError("give exactly one of password or password_hash for the user")
        if self.password_hash and not _HASH_RE.match(self.password_hash):
            raise PlanError("password_hash must be a SHA-512, yescrypt or bcrypt crypt(3) hash")
        if self.password is not None and len(self.password) < 6:
            raise PlanError("user password must have at least 6 characters")


@dataclass
class InstallPlan:
    disk: str
    filesystem: str = "ext4"
    firmware: str = "uefi"
    bootloader: str = "grub"
    hostname: str = "yoicore"
    timezone: str = "UTC"
    locale: str = "en_US.UTF-8"
    keymap: str = "us"
    user: User | None = None
    root_password_hash: str | None = None  # None: root stays locked (sudo is the way in)
    rootfs: Path = Path("/run/yoicore/yoicore-rootfs.tar.zst")
    target: Path = Path("/mnt/yoicore")
    services: tuple[str, ...] = field(default=("dhcpcd", "sysklogd"))

    def validate(self) -> "InstallPlan":
        if not self.disk.startswith("/dev/"):
            raise PlanError(f"disk must be a /dev path, got {self.disk!r}")
        if self.filesystem not in FILESYSTEMS:
            raise PlanError(f"filesystem must be one of {FILESYSTEMS}, got {self.filesystem!r}")
        if self.firmware not in FIRMWARES:
            raise PlanError(f"firmware must be one of {FIRMWARES}, got {self.firmware!r}")
        if self.bootloader not in BOOTLOADERS:
            raise PlanError(f"bootloader must be one of {BOOTLOADERS}")
        if not _HOSTNAME_RE.match(self.hostname):
            raise PlanError(f"invalid hostname: {self.hostname!r}")
        if not re.match(r"^[A-Za-z0-9_+./-]+$", self.timezone) or ".." in self.timezone:
            raise PlanError(f"invalid timezone: {self.timezone!r}")
        if not re.match(r"^[A-Za-z_]+(\.[A-Za-z0-9-]+)?(@\w+)?$", self.locale):
            raise PlanError(f"invalid locale: {self.locale!r}")
        if not re.match(r"^[A-Za-z0-9_-]+$", self.keymap):
            raise PlanError(f"invalid keymap: {self.keymap!r}")
        if self.user is None:
            raise PlanError("a user account is required (root is locked by default)")
        self.user.validate()
        if self.root_password_hash and not _HASH_RE.match(self.root_password_hash):
            raise PlanError("root_password_hash must be a crypt(3) hash")
        if not str(self.target).startswith("/") or str(self.target) == "/":
            raise PlanError("target must be an absolute path other than /")
        return self

    def summary(self) -> str:
        u = self.user
        lines = [
            f"Disk:        {self.disk}  (ALL DATA WILL BE ERASED)",
            "Layout:      GPT: 1 MiB BIOS boot, 512 MiB EFI system, rest root",
            f"Filesystem:  {self.filesystem}",
            f"Boot:        GRUB ({self.firmware.upper()})",
            f"Hostname:    {self.hostname}",
            f"Timezone:    {self.timezone}",
            f"Locale:      {self.locale}   Keymap: {self.keymap}",
            f"User:        {u.name if u else '-'}"
            f"{' (administrator via sudo)' if u and u.sudo else ''}",
            f"Root login:  {'password set' if self.root_password_hash else 'locked'}",
            f"System:      {self.rootfs}",
        ]
        return "\n".join(lines)
