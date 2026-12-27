# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Interactive installer: one menu of entries, an Info panel, then Install.

Layout (architecture §12):

    ┌──────────────── yoiCore-linux installer - yoi-installer 0.1.0 ────────────────┐
      Set up your yoiCore-linux installation
      Configure each entry, then choose Install.
      Internet connection      ┌─ Info ───────────────────────────────────┐
                               │ Timezone: UTC                            │
      Keyboard layout          │                                          │
      Language                 │                                          │
    > Timezone                 │                                          │
      ...                      └──────────────────────────────────────────┘
     ↑↓ move   Enter select   / search   Esc back

This module has no terminal code.  `Hub` is a state machine: `handle(key)`
changes the state, `draw(width, height)` returns drawing operations
(row, column, text, style).  `yoi_installer.screen` paints them with curses;
tests feed keys and read the operations (test plan U-INS-9).
Nothing is written to disk here: the result is a validated InstallPlan.
"""

from __future__ import annotations

import subprocess
import textwrap
from dataclasses import dataclass, field
from pathlib import Path
from typing import Callable
from zoneinfo import available_timezones

from yoi_installer import __version__, wifi
from yoi_installer.disks import Disk
from yoi_installer.plan import DESKTOPS, FILESYSTEMS, InstallPlan, PlanError, User

PRODUCT = "yoiCore-linux"
TITLE = f"{PRODUCT} installer - yoi-installer {__version__}"
LEFT_WIDTH = 28

TIMEZONES = ["UTC", "Europe/Paris", "Europe/Brussels", "Europe/Zurich", "Europe/London",
             "Europe/Berlin", "Europe/Madrid", "Europe/Rome", "America/Montreal",
             "America/New_York", "America/Chicago", "America/Los_Angeles",
             "America/Sao_Paulo", "Africa/Abidjan", "Africa/Casablanca", "Africa/Dakar",
             "Asia/Tokyo", "Asia/Shanghai", "Asia/Kolkata", "Australia/Sydney"]
LOCALES = ["en_US.UTF-8", "en_GB.UTF-8", "fr_FR.UTF-8", "fr_BE.UTF-8", "fr_CA.UTF-8",
           "fr_CH.UTF-8", "de_DE.UTF-8", "es_ES.UTF-8", "it_IT.UTF-8", "pt_BR.UTF-8",
           "ja_JP.UTF-8", "zh_CN.UTF-8"]
KEYMAPS = ["us", "uk", "fr", "fr-latin9", "be-latin1", "cf", "fr_CH", "de", "es", "it",
           "br-abnt2", "jp106"]

# Menu: (key, label); None is a blank separator line.
MENU: list[tuple[str, str] | None] = [
    ("network", "Internet connection"),
    None,
    ("keymap", "Keyboard layout"),
    ("locale", "Language"),
    ("timezone", "Timezone"),
    None,
    ("disk", "Disk"),
    ("filesystem", "Filesystem"),
    ("bootloader", "Bootloader"),
    None,
    ("hostname", "Hostname"),
    ("root", "Root password"),
    ("user", "User account"),
    ("ssh", "SSH server"),
    None,
    ("desktop", "Desktop"),
    None,
    ("install", "Install"),
    ("abort", "Abort"),
]
ENTRIES = [m for m in MENU if m]
REQUIRED = ("disk", "user")


class Cancelled(Exception):
    """The user left the installer; nothing was changed."""


@dataclass
class Settings:
    keymap: str = "us"
    locale: str = "en_US.UTF-8"
    timezone: str = "UTC"
    disk: str | None = None
    filesystem: str = "ext4"
    firmware: str = "uefi"
    hostname: str = "yoicore"
    root_password: str | None = None     # None: root locked
    user_name: str | None = None
    user_password: str | None = None
    ssh: bool = False
    desktop: str = "advina"
    wifi: tuple[str, str | None] | None = None


@dataclass
class Op:
    """One drawing operation."""
    y: int
    x: int
    text: str
    style: str = "text"   # title | heading | text | dim | selected | border |
                          # panel_title | footer | ok | warn | input


# --- prompts (sub-screens) -------------------------------------------------------------------

@dataclass
class Choice:
    title: str
    options: list[tuple[str, str]]          # (value, label)
    on_pick: Callable[[str], None]
    cursor: int = 0
    query: str = ""
    searching: bool = False

    def visible(self) -> list[tuple[str, str]]:
        q = self.query.lower()
        return [o for o in self.options if q in o[0].lower() or q in o[1].lower()]


@dataclass
class TextInput:
    title: str
    help: str
    on_done: Callable[[str], str | None]    # returns an error message, or None
    value: str = ""
    secret: bool = False
    error: str = ""


# --- the hub --------------------------------------------------------------------------------------

@dataclass
class Hub:
    disks: list[Disk]
    firmware: str = "uefi"
    rootfs: Path | None = None
    network_status: Callable[[], str] = field(default=lambda: "unknown")
    wifi_adapter: Callable[[], str | None] = field(default=wifi.adapter)
    settings: Settings = field(default_factory=Settings)
    cursor: int = 0                     # index in ENTRIES
    prompt: Choice | TextInput | None = None
    message: str = ""
    message_style: str = "dim"
    done: bool = False
    plan: InstallPlan | None = None

    def _offline(self) -> bool:
        # The desktop comes from the yoiCore binhost: it needs Internet.
        return self.network_status().startswith("offline")

    def __post_init__(self):
        self.settings.firmware = self.firmware
        if self._offline():
            self.settings.desktop = "none"
        if len(self.disks) == 1:
            self.settings.disk = self.disks[0].path

    # -- keys -------------------------------------------------------------------------------
    def handle(self, key: str) -> None:
        """Keys: up, down, pgup, pgdn, home, end, enter, esc, backspace, or one character."""
        if self.done:
            return
        if isinstance(self.prompt, Choice):
            self._handle_choice(self.prompt, key)
        elif isinstance(self.prompt, TextInput):
            self._handle_text(self.prompt, key)
        else:
            self._handle_menu(key)

    def _handle_menu(self, key: str) -> None:
        if key in ("up", "k"):
            self.cursor = (self.cursor - 1) % len(ENTRIES)
        elif key in ("down", "j"):
            self.cursor = (self.cursor + 1) % len(ENTRIES)
        elif key in ("home", "pgup"):
            self.cursor = 0
        elif key in ("end", "pgdn"):
            self.cursor = len(ENTRIES) - 1
        elif key == "esc":
            self.cursor = ENTRIES.index(("abort", "Abort"))
        elif key == "enter":
            self.message = ""
            getattr(self, "_open_" + ENTRIES[self.cursor][0])()

    def _handle_choice(self, c: Choice, key: str) -> None:
        vis = c.visible()
        if c.searching and key not in ("up", "down", "enter", "esc", "pgup", "pgdn"):
            if key == "backspace":
                c.query = c.query[:-1]
            elif len(key) == 1 and key.isprintable():
                c.query += key
            c.cursor = 0
            return
        if key == "up" and vis:
            c.cursor = (c.cursor - 1) % len(vis)
        elif key == "down" and vis:
            c.cursor = (c.cursor + 1) % len(vis)
        elif key == "pgup":
            c.cursor = max(0, c.cursor - 10)
        elif key == "pgdn" and vis:
            c.cursor = min(len(vis) - 1, c.cursor + 10)
        elif key == "/":
            c.searching, c.query, c.cursor = True, "", 0
        elif key == "esc":
            if c.searching:
                c.searching, c.query, c.cursor = False, "", 0
            else:
                self.prompt = None
        elif key == "enter" and vis:
            self.prompt = None
            c.on_pick(vis[c.cursor][0])

    def _handle_text(self, t: TextInput, key: str) -> None:
        if key == "esc":
            self.prompt = None
        elif key == "backspace":
            t.value = t.value[:-1]
        elif key == "enter":
            prompt = self.prompt
            error = t.on_done(t.value)
            if error:
                t.error, t.value = error, ""
            elif self.prompt is prompt:     # on_done may open the next prompt
                self.prompt = None
        elif len(key) == 1 and key.isprintable():
            t.value += key
            t.error = ""

    # -- entries -------------------------------------------------------------------------------------
    def _choose(self, title, options, current, setter):
        values = [o[0] for o in options]
        self.prompt = Choice(title, options, setter,
                             cursor=values.index(current) if current in values else 0)

    def _set(self, attr):
        return lambda v: setattr(self.settings, attr, v)

    def _open_network(self):
        self.message_style = "dim"
        iface = self.wifi_adapter()
        if not iface:
            self.message = "No Wi-Fi card found: plug in a network cable."
            return
        networks = wifi.scan(iface)
        if not networks:
            self.message = "No Wi-Fi network found. Enter: search again."
            return
        security = dict(networks)

        def connect(ssid, password):
            if not wifi.connect(iface, ssid, password):
                return f"Cannot connect to {ssid}. Wrong password?"
            self.settings.wifi = (ssid, password)
            if self.settings.desktop == "none":     # it was offline until now
                self.settings.desktop = Settings.desktop
            self.message, self.message_style = f"Connected to {ssid}.", "ok"
            return None

        def pick(ssid):
            if security[ssid] == "open":
                self.message = connect(ssid, None) or self.message
            elif security[ssid] == "psk":
                self.prompt = TextInput(f"Password of {ssid}", "Wi-Fi password, then wait a few seconds.",
                                        lambda v: connect(ssid, v) if 8 <= len(v) <= 63
                                        else "From 8 to 63 characters.", secret=True)
            else:
                self.message = f"{ssid}: networks with a user name are not supported here."
        self._choose("Wi-Fi network", [(n, f"{n} (open)" if sec == "open" else n)
                                       for n, sec in networks], None, pick)

    def _open_keymap(self):
        self._choose("Keyboard layout", [(k, k) for k in KEYMAPS], self.settings.keymap,
                     self._set_keymap)

    def _set_keymap(self, keymap):
        """Use the layout at once: the passwords must be typed as at the first login."""
        s = self.settings
        if keymap == s.keymap:
            return
        s.keymap = keymap
        try:
            loaded = subprocess.run(["loadkeys", keymap], capture_output=True).returncode == 0
        except OSError:
            loaded = False
        self.message, self.message_style = "", "warn"
        if not loaded:
            self.message = "This terminal keeps its own layout; the installed system uses " + keymap + "."
        if s.root_password or s.user_password:
            s.root_password = s.user_name = s.user_password = None
            self.message = "Layout changed: enter the root password and the user again."

    def _open_locale(self):
        self._choose("Language", [(lc, lc) for lc in LOCALES], self.settings.locale,
                     self._set("locale"))

    def _open_timezone(self):
        self._choose("Timezone", [(z, z) for z in dict.fromkeys(TIMEZONES + sorted(available_timezones()))], self.settings.timezone,
                     self._set("timezone"))

    def _open_disk(self):
        if not self.disks:
            self.message, self.message_style = "No suitable disk (16 GiB or more).", "warn"
            return
        self._choose("Disk (ALL DATA ON IT WILL BE ERASED)",
                     [(d.path, f"{d.path}  {d.label()}") for d in self.disks],
                     self.settings.disk, self._set("disk"))

    def _open_filesystem(self):
        self._choose("Filesystem", [("ext4", "ext4 (recommended)"),
                                    ("btrfs", "btrfs (single volume)")],
                     self.settings.filesystem, self._set("filesystem"))

    def _open_bootloader(self):
        self._choose("Bootloader", [("uefi", "GRUB, UEFI"), ("bios", "GRUB, BIOS (legacy)")],
                     self.settings.firmware, self._set("firmware"))

    def _open_desktop(self):
        if self._offline():
            self.message = "No network: connect first (Internet connection), the desktop is downloaded."
            self.message_style = "warn"
            return
        self._choose("Desktop", [(name, label) for name, (label, _) in DESKTOPS.items()],
                     self.settings.desktop, self._set("desktop"))

    def _open_hostname(self):
        def done(v):
            try:
                InstallPlan(disk="/dev/x", hostname=v, user=User("x", password="xxxxxx")).validate()
            except PlanError as exc:
                return str(exc)
            self.settings.hostname = v
            return None
        self.prompt = TextInput("Hostname", "Letters, digits and '-' (e.g. yoicore).", done,
                                value=self.settings.hostname)

    def _password_pair(self, title, store):
        def first(v):
            if not v:
                return "Type a password."

            def second(w):
                if w != v:
                    return "Passwords do not match."
                store(v)
                return None
            self.prompt = TextInput(title, "Type the password again.", second, secret=True)
            return None
        self.prompt = TextInput(title, "Any length; a long one is safer.", first, secret=True)

    def _open_root(self):
        def pick(v):
            if v == "locked":
                self.settings.root_password = None
            else:
                self._password_pair("Root password", self._set("root_password"))
        self._choose("Root password",
                     [("locked", "Locked (recommended: administer with sudo)"),
                      ("set", "Set a root password")],
                     "set" if self.settings.root_password else "locked", pick)

    def _open_user(self):
        def name_done(v):
            try:
                User(v, password="xxxxxx").validate()
            except PlanError as exc:
                return str(exc)
            self.settings.user_name = v
            self._password_pair(f"Password for {v}", self._set("user_password"))
            return None
        self.prompt = TextInput("User account", "Administrator account (sudo).", name_done,
                                value=self.settings.user_name or "")

    def _open_ssh(self):
        self._choose("SSH server", [("no", "Disabled (default)"), ("yes", "Enabled (sshd)")],
                     "yes" if self.settings.ssh else "no",
                     lambda v: setattr(self.settings, "ssh", v == "yes"))

    def _open_abort(self):
        self.done, self.plan = True, None

    def _open_install(self):
        missing = self.missing()
        if missing:
            self.message = "Set first: " + ", ".join(missing)
            self.message_style = "warn"
            return
        try:
            plan = self.build_plan()
        except PlanError as exc:
            self.message, self.message_style = str(exc), "warn"
            return

        def confirm(v):
            if v != "YES":
                return "Type YES (capital letters) to install, or Esc to go back."
            self.done, self.plan = True, plan
            return None
        self.prompt = TextInput("Install", f"Type YES to ERASE {plan.disk} and install.", confirm)

    # -- model ----------------------------------------------------------------------------------------
    def missing(self) -> list[str]:
        s = self.settings
        out = []
        if not s.disk:
            out.append("Disk")
        if not (s.user_name and s.user_password):
            out.append("User account")
        return out

    def build_plan(self) -> InstallPlan:
        s = self.settings
        kw = dict(disk=s.disk, filesystem=s.filesystem, firmware=s.firmware,
                  hostname=s.hostname, timezone=s.timezone, locale=s.locale, keymap=s.keymap,
                  user=User(s.user_name, password=s.user_password, sudo=True),
                  root_password=s.root_password, desktop=s.desktop, wifi=s.wifi)
        if s.ssh:
            kw["services"] = InstallPlan.services + ("sshd",)
        if self.rootfs:
            kw["rootfs"] = self.rootfs
        return InstallPlan(**kw).validate()

    def value(self, key: str) -> str:
        s = self.settings
        return {
            "network": self.network_status(),
            "keymap": s.keymap,
            "locale": s.locale,
            "timezone": s.timezone,
            "disk": s.disk or "not set",
            "filesystem": s.filesystem,
            "bootloader": f"GRUB ({s.firmware.upper()})",
            "hostname": s.hostname,
            "root": "set" if s.root_password else "locked",
            "user": f"{s.user_name} (sudo)" if s.user_name and s.user_password else "not set",
            "ssh": "enabled" if s.ssh else "disabled",
            "desktop": s.desktop,
        }.get(key, "")

    def info(self, key: str) -> list[tuple[str, str]]:
        """Lines of the Info panel for a menu entry: (text, style)."""
        label = dict(ENTRIES)[key]
        if key == "install":
            missing = self.missing()
            if missing:
                return [("Not ready. Set first:", "warn")] + [(f"  - {m}", "warn") for m in missing]
            lines = [("Ready. Summary:", "ok"), ("", "text")]
            lines += [(line, "text") for line in self.build_plan().summary().splitlines()]
            if self._offline():
                lines += [("", "text"), ("No Internet: NO DESKTOP will be installed, only a text console.", "warn"),
                          ("See Internet connection, the first entry.", "warn")]
            return lines
        if key == "abort":
            return [("Leave the installer. Nothing has been written to disk.", "text")]
        lines = [(f"{label}: {self.value(key)}", "text"), ("", "text")]
        if key == "disk":
            for d in self.disks:
                mark = "*" if d.path == self.settings.disk else " "
                lines.append((f"{mark} {d.path}  {d.label()}", "dim"))
            lines += [("", "text"), ("The whole disk is used (GPT): BIOS boot,", "dim"),
                      ("EFI system partition, root.", "dim")]
        elif key == "network":
            lines.append(("Needed for the desktop only: the base system is on this medium.", "dim"))
            if self._offline():
                lines += [("", "text"), ("Cable: plug it in and wait a few seconds.", "dim"),
                          ("Wi-Fi: press Enter, then wait a few seconds.", "dim")]
        elif key == "root":
            lines.append(("Locked by default; the user administers with sudo.", "dim"))
        elif key == "desktop":
            lines.append(("Downloaded during the installation: needs Internet.", "dim"))
            if login := DESKTOPS[self.settings.desktop][1]:
                screen = {"gdm": "GDM", "sddm": "SDDM", "lightdm": "LightDM"}.get(login, login)
                lines += [("", "text"), ("Installed with it:", "text"),
                          (f"  its login screen ({screen})", "dim"),
                          ("  its applications, Firefox, Flatpak", "dim"),
                          ("  sound, network, Bluetooth, graphics drivers", "dim")]
        elif key == "bootloader":
            lines.append((f"Firmware detected: {self.firmware.upper()}.", "dim"))
        elif key in REQUIRED and self.value(key) == "not set":
            lines.append(("Required.", "warn"))
        return lines

    # -- drawing --------------------------------------------------------------------------------------
    def draw(self, width: int = 100, height: int = 30) -> list[Op]:
        width, height = max(width, 72), max(height, 22)
        ops = [Op(0, 0, TITLE.center(width), "title"),
               Op(2, 2, f"Set up your {PRODUCT} installation", "heading"),
               Op(3, 2, "Configure each entry, then choose Install.", "text")]
        top, bottom = 5, height - 3
        px, pw = LEFT_WIDTH + 4, width - LEFT_WIDTH - 6
        prompt = self.prompt

        # left column: menu, or the options of a choice
        if isinstance(prompt, Choice):
            ops += self._draw_choice(prompt, top, bottom)
        else:
            entry_rows = [i for i, m in enumerate(MENU)]
            for row, m in zip(entry_rows, MENU):
                y = top + row
                if m is None or y > bottom:
                    continue
                selected = ENTRIES.index(m) == self.cursor and prompt is None
                text = ("> " if selected else "  ") + m[1]
                style = "selected" if selected else "text"
                if m[0] in REQUIRED and self.value(m[0]) == "not set" and not selected:
                    ops.append(Op(y, 1, text, style))
                    ops.append(Op(y, 1 + len(text) + 1, "*", "warn"))
                    continue
                ops.append(Op(y, 1, text.ljust(LEFT_WIDTH), style))

        # right panel
        title = "Info"
        if isinstance(prompt, TextInput):
            title = prompt.title
        elif isinstance(prompt, Choice):
            title = prompt.title
        ops += _box(top - 1, px, pw, bottom - top + 2, title)
        lines = _wrap(self._panel_lines(pw - 4), pw - 4)
        for i, (text, style) in enumerate(lines[: bottom - top]):
            ops.append(Op(top + i, px + 2, text, style))

        # status message and footer
        if self.message:
            ops.append(Op(height - 2, 2, self.message[: width - 4], self.message_style))
        ops.append(Op(height - 1, 0, self._footer().ljust(width), "footer"))
        return ops

    def _draw_choice(self, c: Choice, top: int, bottom: int) -> list[Op]:
        ops = []
        vis = c.visible()
        rows = bottom - top - (1 if c.searching else 0)
        start = max(0, min(c.cursor - rows // 2, len(vis) - rows))
        y = top
        if c.searching:
            ops.append(Op(y, 1, f" / {c.query}_".ljust(LEFT_WIDTH), "input"))
            y += 1
        if not vis:
            ops.append(Op(y, 3, "(no match)", "dim"))
        for i, (_, label) in enumerate(vis[start:start + rows]):
            selected = start + i == c.cursor
            text = ("> " if selected else "  ") + label
            ops.append(Op(y + i, 1, text[:LEFT_WIDTH].ljust(LEFT_WIDTH),
                          "selected" if selected else "text"))
        if start + rows < len(vis):
            ops.append(Op(bottom, LEFT_WIDTH // 2, "▼", "dim"))
        if start > 0:
            ops.append(Op(top - 1 if not c.searching else top - 1, LEFT_WIDTH // 2, "▲", "dim"))
        return ops

    def _panel_lines(self, width: int) -> list[tuple[str, str]]:
        p = self.prompt
        if isinstance(p, TextInput):
            shown = "•" * len(p.value) if p.secret else p.value
            lines = [(p.help, "dim"), ("", "text"),
                     (f"[ {shown}_".ljust(width - 1) + "]", "input")]
            if p.error:
                lines += [("", "text"), (p.error, "warn")]
            return lines
        if isinstance(p, Choice):
            vis = p.visible()
            if not vis:
                return [("No option matches the search.", "warn")]
            value, label = vis[p.cursor]
            return [(label, "text"), ("", "text"),
                    ("Enter to select, Esc to keep the current value.", "dim")]
        return self.info(ENTRIES[self.cursor][0])

    def _footer(self) -> str:
        if isinstance(self.prompt, TextInput):
            return " Type the value   Enter confirm   Backspace erase   Esc back"
        if isinstance(self.prompt, Choice):
            if self.prompt.searching:
                return " Type to filter   ↑↓ move   Enter select   Esc clear search"
            return " ↑↓ move   Enter select   / search   Esc back"
        return " ↑↓ move   Enter select   Esc abort"


def _wrap(lines: list[tuple[str, str]], width: int) -> list[tuple[str, str]]:
    """Wrap long panel lines; continuation lines keep the value column
    ("Layout:      GPT: ..." continues under "GPT")."""
    out = []
    for text, style in lines:
        if len(text) <= width:
            out.append((text, style))
            continue
        head = len(text) - len(text.lstrip(" "))
        if ":" in text[:16]:
            value_col = text.index(":") + 1
            while value_col < len(text) and text[value_col] == " ":
                value_col += 1
            head = value_col if value_col < width // 2 else head
        for i, part in enumerate(textwrap.wrap(text, width, subsequent_indent=" " * head,
                                               break_long_words=True)):
            out.append((part, style))
    return out


def _box(y: int, x: int, w: int, h: int, title: str) -> list[Op]:
    head = "┌─ " + title + " " + "─" * max(0, w - len(title) - 5) + "┐"
    ops = [Op(y, x, head[:w - 1] + "┐" if len(head) > w else head, "border"),
           Op(y, x + 3, title, "panel_title")]
    for row in range(y + 1, y + h - 1):
        ops.append(Op(row, x, "│", "border"))
        ops.append(Op(row, x + w - 1, "│", "border"))
    ops.append(Op(y + h - 1, x, "└" + "─" * (w - 2) + "┘", "border"))
    return ops


def text_screen(ops: list[Op], width: int, height: int) -> list[str]:
    """Render operations to plain text lines (tests, logs)."""
    grid = [[" "] * width for _ in range(height)]
    for op in ops:
        for i, ch in enumerate(op.text):
            if 0 <= op.y < height and 0 <= op.x + i < width:
                grid[op.y][op.x + i] = ch
    return ["".join(r).rstrip() for r in grid]


def run(hub: Hub, screen_runner) -> InstallPlan:
    """Drive the hub with a screen runner (yoi_installer.screen.run_curses)."""
    screen_runner(hub)
    if hub.plan is None:
        raise Cancelled()
    return hub.plan
