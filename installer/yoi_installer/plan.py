# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""InstallPlan: everything the installer will do, validated before any write."""

from __future__ import annotations

import re
import uuid
from dataclasses import dataclass, field
from pathlib import Path

from yoi_installer.disks import FreeSpace, Manual

FILESYSTEMS = ("ext4", "btrfs")
FIRMWARES = ("uefi", "bios")
BOOTLOADERS = ("grub",)
# Desktops the installer can add from the yoiCore binhost (architecture C51, C54, C74):
# name -> (label, login screen of its set).  Only those that started in the VM test.
DESKTOPS = {
    "kde": ("KDE Plasma (recommended)", "sddm"),
    "advina": ("advina", "greetd"),
    "gnome": ("GNOME", "gdm"),
    "xfce": ("XFCE", "lightdm"),
    "cinnamon": ("Cinnamon", "lightdm"),
    "mate": ("MATE", "lightdm"),
    "lxqt": ("LXQt", "sddm"),
    "cosmic": ("COSMIC", "cosmic-greeter"),
    "budgie": ("Budgie", "lightdm"),
    "pantheon": ("Pantheon", "lightdm"),
    "enlightenment": ("Enlightenment", "lightdm"),
    "gnome-flashback": ("GNOME Flashback", "lightdm"),
    "lxde": ("LXDE (light)", "lightdm"),
    # Wayland window managers
    "hyprland": ("Hyprland (tiling)", "greetd"),
    "niri": ("niri (tiling)", "greetd"),
    "dms": ("DankMaterialShell on niri", "greetd"),
    "sway": ("sway (tiling)", "greetd"),
    "swayfx": ("SwayFX (tiling)", "greetd"),
    "river": ("river (tiling)", "greetd"),
    "mango": ("mango (tiling)", "greetd"),
    "miracle": ("Miracle (tiling)", "greetd"),
    "dwl": ("dwl (tiling)", "greetd"),
    "wayfire": ("Wayfire", "greetd"),
    "labwc": ("labwc (light)", "greetd"),
    # X11 window managers
    "i3": ("i3 (tiling, X11)", "lightdm"),
    "awesome": ("awesome (tiling, X11)", "lightdm"),
    "bspwm": ("bspwm (tiling, X11)", "lightdm"),
    "dwm": ("dwm (tiling, X11)", "lightdm"),
    "herbstluftwm": ("herbstluftwm (tiling, X11)", "lightdm"),
    "notion": ("Notion (tiling, X11)", "lightdm"),
    "qtile": ("Qtile (tiling, X11)", "lightdm"),
    "spectrwm": ("spectrwm (tiling, X11)", "lightdm"),
    "stumpwm": ("StumpWM (tiling, X11)", "lightdm"),
    "xmonad": ("xmonad (tiling, X11)", "lightdm"),
    "openbox": ("Openbox (light, X11)", "lightdm"),
    "berry": ("berry (light, X11)", "lightdm"),
    "blackbox": ("Blackbox (light, X11)", "lightdm"),
    "ctwm": ("CTWM (light, X11)", "lightdm"),
    "cwm": ("cwm (light, X11)", "lightdm"),
    "e16": ("Enlightenment 16 (X11)", "lightdm"),
    "fluxbox": ("Fluxbox (light, X11)", "lightdm"),
    "fvwm3": ("FVWM3 (light, X11)", "lightdm"),
    "icewm": ("IceWM (light, X11)", "lightdm"),
    "jwm": ("JWM (light, X11)", "lightdm"),
    "pekwm": ("PekWM (light, X11)", "lightdm"),
    "windowmaker": ("Window Maker (X11)", "lightdm"),
    "none": ("None (text console)", None),
}
DEFAULT_GROUPS = ("wheel", "audio", "video", "users")

_HOSTNAME_RE = re.compile(r"^(?!-)[a-z0-9-]{1,63}(?<!-)$")
_USERNAME_RE = re.compile(r"^[a-z_][a-z0-9_-]{0,31}$")
_RESERVED_USERS = {"root", "bin", "daemon", "adm", "lp", "sync", "shutdown", "halt",
                   "mail", "news", "uucp", "operator", "portage", "nobody", "sshd"}
_HASH_RE = re.compile(r"^\$(6|y|7|2b)\$")
_CMDLINE_RE = re.compile(r"^[A-Za-z0-9_.,=:/+ -]*$")
_SSH_KEY_RE = re.compile(
    r"^(ssh-ed25519|ssh-rsa|ecdsa-sha2-nistp(256|384|521)|sk-ssh-ed25519@openssh\.com)"
    r" [A-Za-z0-9+/=]+( [^\n]*)?$")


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
            raise PlanError(f"invalid user name: {self.name!r} (small letters, digits, - and _; "
                            "some names are taken by the system)")
        if bool(self.password) == bool(self.password_hash):
            raise PlanError("give exactly one of password or password_hash for the user")
        if self.password_hash and not _HASH_RE.match(self.password_hash):
            raise PlanError("password_hash must be a SHA-512, yescrypt or bcrypt crypt(3) hash")


@dataclass
class InstallPlan:
    disk: str
    filesystem: str = "btrfs"
    firmware: str = "uefi"
    bootloader: str = "grub"
    hostname: str = "yoicore"
    timezone: str = "UTC"
    locale: str = "en_US.UTF-8"
    keymap: str = "us"
    user: User | None = None
    root_password_hash: str | None = None  # None: root stays locked (sudo is the way in)
    root_password: str | None = None       # plain text (interactive installer only)
    # The system image: the live medium's own squashfs (C54), listed in SHA256SUMS.
    rootfs: Path = Path("/run/yoicore/yoicore-rootfs.squashfs")
    target: Path = Path("/mnt/yoicore")
    services: tuple[str, ...] = field(default=("dhcpcd", "sysklogd", "chronyd"))
    # Unattended/test installs (test plan E2E-2): extra kernel parameters such
    # as a serial console, and SSH public keys for the user (enables sshd).
    kernel_cmdline: str = ""
    ssh_authorized_keys: tuple[str, ...] = ()
    # A key of DESKTOPS: installed from the yoiCore binhost (needs Internet).
    desktop: str = "none"
    nvidia: bool = True             # a card of NVIDIA is there: install its driver
    # (name, password or None) of the network used during the installation.
    wifi: tuple[str, str | None] | None = None
    wifi_hidden: bool = False       # it does not announce its name
    # Encrypt the root file system (LUKS2, C96) with this password, asked at each start.
    encryption_password: str | None = field(default=None, repr=False)
    luks_uuid: str = field(default_factory=lambda: str(uuid.uuid4()))
    # Install there and keep the other partitions (C108); None: erase the whole disk.
    free: FreeSpace | None = None
    # The partitions the user made (C156); not together with free.
    manual: Manual | None = None
    # Names the new partitions (EFI, /boot, root) there: their numbers are only known afterwards.
    part_uuids: tuple[str, str, str] = field(
        default_factory=lambda: (str(uuid.uuid4()), str(uuid.uuid4()), str(uuid.uuid4())))

    def validate(self) -> "InstallPlan":
        if not self.disk.startswith("/dev/"):
            raise PlanError(f"disk must be a /dev path, got {self.disk!r}")
        if self.filesystem not in FILESYSTEMS:
            raise PlanError(f"filesystem must be one of {FILESYSTEMS}, got {self.filesystem!r}")
        if self.firmware not in FIRMWARES:
            raise PlanError(f"firmware must be one of {FIRMWARES}, got {self.firmware!r}")
        if self.free and self.firmware != "uefi":
            raise PlanError("installing in free space needs UEFI: choose the UEFI bootloader, or erase the disk")
        if self.manual and (why := self.manual.problem(self.firmware, self.need_boot())):
            raise PlanError(f"{self.disk}: {why}")
        if self.bootloader not in BOOTLOADERS:
            raise PlanError(f"bootloader must be one of {BOOTLOADERS}")
        if self.desktop not in DESKTOPS:
            raise PlanError(f"desktop must be one of {tuple(DESKTOPS)}, got {self.desktop!r}")
        if not _HOSTNAME_RE.match(self.hostname):
            raise PlanError(f"invalid hostname: {self.hostname!r} (small letters, digits and -)")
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
        if self.root_password == "":
            raise PlanError("the root password is empty")
        if self.encryption_password is not None and not (
                self.encryption_password and self.encryption_password.isascii()
                and self.encryption_password.isprintable()):
            # The start screen may read accents in another way: the disk would stay locked.
            raise PlanError("Use letters without accents, digits and signs for the encryption password.")
        if not _CMDLINE_RE.match(self.kernel_cmdline):
            raise PlanError("kernel_cmdline may only hold letters, digits and ._,=:/+- and spaces")
        for key in self.ssh_authorized_keys:
            if not _SSH_KEY_RE.match(key):
                raise PlanError(f"invalid ssh public key: {key[:40]!r}")
        if not str(self.target).startswith("/") or str(self.target) == "/":
            raise PlanError("target must be an absolute path other than /")
        return self

    def need_boot(self) -> str:
        return ("an encrypted disk" if self.encryption_password is not None
                else "btrfs" if self.filesystem == "btrfs" else "")

    @property
    def own_boot(self) -> bool:
        """/boot is a partition of its own (disks.sfdisk_script)."""
        return bool(self.need_boot() or self.manual and "/boot" in self.manual.uses)

    def summary(self) -> str:
        u, m = self.user, self.manual
        lines = [
            f"Disk:        {self.disk}  (partitions chosen by hand)",
            "FORMATTED:   " + ", ".join(f"{node} ({mount})" for mount, node in m.formatted().items()),
            "Kept:        " + (", ".join(
                p.node + next((f" ({mount})" for mount, node in m.uses.items() if node == p.node), "")
                for p in m.parts if p.node not in m.formatted().values()) or "nothing"),
        ] if m else [
            f"Disk:        {self.disk}  (ALL DATA WILL BE ERASED)",
            "Layout:      GPT: 1 MiB BIOS boot, 512 MiB EFI system, "
            + ("1 GiB /boot, " if self.own_boot else "")
            + ("rest encrypted root" if self.encryption_password else "rest root"),
        ] if not self.free else [
            f"Disk:        {self.disk}  (only its free space is used)",
            f"Kept:        {', '.join(self.free.kept)}",
            f"Created:     in {self.free.size_gib:.1f} GiB of free space: 512 MiB EFI system, "
            + ("1 GiB /boot, " if self.own_boot else "")
            + ("rest encrypted root" if self.encryption_password else "rest root"),
        ]
        lines += [
            f"Encryption:  {'yes, password asked at each start' if self.encryption_password else 'no'}"
            + (f", NOT for {' and '.join(apart)}" if self.encryption_password and (
                apart := [x for x in ("/home", "swap") if m and x in m.uses]) else ""),
            f"Filesystem:  {self.filesystem}",
            f"Boot:        GRUB ({self.firmware.upper()})",
            f"Hostname:    {self.hostname}",
            f"Timezone:    {self.timezone}",
            f"Locale:      {self.locale}   Keymap: {self.keymap}",
            f"User:        {u.name if u else '-'}"
            f"{' (administrator via sudo)' if u and u.sudo else ''}",
            f"Root login:  {'password set' if self.root_password_hash or self.root_password else 'locked'}",
            f"Desktop:     {DESKTOPS[self.desktop][0]}{'' if self.desktop == 'none' else ', graphical login'}",
            f"System:      {self.rootfs}",
        ]
        if self.kernel_cmdline:
            lines.append(f"Kernel args: {self.kernel_cmdline}")
        if self.ssh_authorized_keys:
            lines.append(f"SSH:         {len(self.ssh_authorized_keys)} key(s), sshd enabled")
        return "\n".join(lines)
