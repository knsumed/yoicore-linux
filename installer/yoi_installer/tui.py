# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Interactive wizard (architecture §12).

The wizard only *collects* answers and returns a validated InstallPlan; it
never runs an installation command (test plan U-INS-7).  The UI is an object
with menu/input/password/yesno/msg methods: `DialogUI` uses the `dialog`
program, tests use a scripted fake.
"""

from __future__ import annotations

import subprocess
from typing import Callable, Protocol

from yoi_installer.disks import Disk
from yoi_installer.plan import FILESYSTEMS, InstallPlan, PlanError, User

TITLE = "yoiCore-linux installer"
TIMEZONES = ["UTC", "Europe/Paris", "Europe/Brussels", "Europe/Zurich", "America/Montreal",
             "America/New_York", "America/Los_Angeles", "Asia/Tokyo"]
LOCALES = ["en_US.UTF-8", "fr_FR.UTF-8", "fr_BE.UTF-8", "fr_CA.UTF-8", "fr_CH.UTF-8",
           "de_DE.UTF-8", "es_ES.UTF-8", "ja_JP.UTF-8"]
KEYMAPS = ["us", "fr", "fr-latin9", "be-latin1", "cf", "fr_CH", "de", "uk"]


class Cancelled(Exception):
    """The user left the wizard; nothing was changed."""


class UI(Protocol):
    def menu(self, text: str, items: list[tuple[str, str]], default: str | None = None) -> str: ...
    def input(self, text: str, default: str = "") -> str: ...
    def password(self, text: str) -> str: ...
    def yesno(self, text: str, default_no: bool = False) -> bool: ...
    def msg(self, text: str) -> None: ...


class DialogUI:
    """UI backed by the `dialog` program (ncurses)."""

    def __init__(self, backtitle: str = TITLE):
        self.backtitle = backtitle

    def _dialog(self, *args: str) -> tuple[int, str]:
        proc = subprocess.run(["dialog", "--stdout", "--backtitle", self.backtitle,
                               "--title", TITLE, *args], capture_output=True, text=True)
        return proc.returncode, proc.stdout.strip()

    def menu(self, text, items, default=None):
        args: list[str] = []
        if default:
            args += ["--default-item", default]
        flat = [x for item in items for x in item]
        rc, out = self._dialog(*args, "--menu", text, "20", "72", "12", *flat)
        if rc != 0:
            raise Cancelled()
        return out

    def input(self, text, default=""):
        rc, out = self._dialog("--inputbox", text, "10", "60", default)
        if rc != 0:
            raise Cancelled()
        return out

    def password(self, text):
        rc, out = self._dialog("--insecure", "--passwordbox", text, "10", "60")
        if rc != 0:
            raise Cancelled()
        return out

    def yesno(self, text, default_no=False):
        args = ["--defaultno"] if default_no else []
        rc, _ = self._dialog(*args, "--yesno", text, "22", "76")
        return rc == 0

    def msg(self, text):
        self._dialog("--msgbox", text, "12", "64")


def _ask_until_valid(ui: UI, ask: Callable[[], str], check: Callable[[str], None]) -> str:
    while True:
        value = ask()
        try:
            check(value)
            return value
        except PlanError as exc:
            ui.msg(str(exc))


def wizard(ui: UI, disks: list[Disk], firmware: str, rootfs=None) -> InstallPlan:
    """Collect every answer; return a validated plan.  Raises Cancelled."""
    if not disks:
        ui.msg("No suitable disk found (at least 16 GiB, not read-only).")
        raise Cancelled()

    disk = ui.menu("Disk to install on. ALL DATA ON IT WILL BE ERASED.",
                   [(d.path, d.label()) for d in disks])
    fs = ui.menu("Filesystem for the root partition",
                 [("ext4", "ext4 (default, recommended)"),
                  ("btrfs", "btrfs (no snapshot layout in this version)")], default="ext4")
    if fs not in FILESYSTEMS:
        raise Cancelled()
    ui.msg(f"Boot loader: GRUB, {firmware.upper()} mode (detected).")

    def check_host(v):
        InstallPlan(disk=disk, hostname=v, user=User("x", password="xxxxxx")).validate()
    hostname = _ask_until_valid(ui, lambda: ui.input("Hostname", "yoicore"), check_host)
    timezone = ui.menu("Timezone", [(z, "") for z in TIMEZONES], default="UTC")
    locale = ui.menu("Language (locale)", [(lc, "") for lc in LOCALES], default="en_US.UTF-8")
    keymap = ui.menu("Console keyboard layout", [(k, "") for k in KEYMAPS], default="us")

    def check_user(v):
        User(v, password="xxxxxx").validate()
    name = _ask_until_valid(ui, lambda: ui.input("User name (administrator via sudo)"),
                            check_user)
    while True:
        pw = ui.password(f"Password for {name}")
        if pw != ui.password("Repeat the password"):
            ui.msg("Passwords do not match.")
            continue
        try:
            User(name, password=pw).validate()
            break
        except PlanError as exc:
            ui.msg(str(exc))

    kwargs = dict(disk=disk, filesystem=fs, firmware=firmware, hostname=hostname,
                  timezone=timezone, locale=locale, keymap=keymap,
                  user=User(name, password=pw, sudo=True))
    if rootfs:
        kwargs["rootfs"] = rootfs
    plan = InstallPlan(**kwargs).validate()

    if not ui.yesno("Please check the installation:\n\n" + plan.summary()
                    + "\n\nStart the installation now?", default_no=True):
        raise Cancelled()
    return plan
