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

import grp
import pwd
import subprocess
import textwrap
import threading
import time
from dataclasses import dataclass, field, replace
from pathlib import Path
from typing import Callable
from zoneinfo import available_timezones

from yoi_installer import __version__, wifi
from yoi_installer.disks import KEEP, MOUNTS, Disk, FreeSpace, Manual, Partition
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
KEYMAPS = ["us", "uk", "fr", "fr-latin9", "fr-bepo", "be-latin1", "cf", "fr_CH", "de", "de_CH-latin1",
           "es", "it", "pt-latin1", "br-abnt2", "la-latin1", "nl", "dk-latin1", "no-latin1",
           "sv-latin1", "fi", "pl2", "cz", "sk-qwertz", "hu", "ro", "croat", "slovene", "trq",
           "jp106", "us-acentos", "dvorak"]
AGAIN = "\n"      # "Search again": no network has this name
HIDDEN = "\n\n"   # "Hidden network": its name is typed
CFDISK, DONE = "cfdisk", "done"     # not names of partitions: those start with /dev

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
    ("encryption", "Disk encryption"),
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
    free: FreeSpace | None = None       # install there; neither: erase the disk
    manual: Manual | None = None
    filesystem: str = "btrfs"
    encryption_password: str | None = None      # None: not encrypted
    firmware: str = "uefi"
    hostname: str = "yoicore"
    root_password: str | None = None     # None: root locked
    user_name: str | None = None
    user_password: str | None = None
    ssh: bool = False
    desktop: str = "kde"
    wifi: tuple[str, str | None] | None = None
    wifi_hidden: bool = False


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
    help: str = ""
    on_esc: Callable[[], None] | None = None    # back to the question before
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


def locales(supported: Path = Path("/usr/share/i18n/SUPPORTED")) -> list[str]:
    """The usual ones first, then every UTF-8 one of the C library."""
    try:
        lines = supported.read_text().splitlines()
    except OSError:
        lines = []
    return list(dict.fromkeys(LOCALES + [w.split()[0] for w in lines
                                         if w.endswith(" UTF-8") and w[0] != "C"]))


# --- the hub --------------------------------------------------------------------------------------

@dataclass
class Hub:
    disks: list[Disk]
    firmware: str = "uefi"
    rootfs: Path | None = None
    network_status: Callable[[], str] = field(default=lambda: "unknown")
    wifi_adapter: Callable[[], str | None] = field(default=wifi.adapter)
    # Where to install beside another system, or why it cannot be done.
    free_space: Callable[[str], FreeSpace | str] = field(default=lambda disk: "unknown")
    partitions: Callable[[str], Manual] = field(default=lambda disk: Manual("", "", ()))
    partitioned: bool = False           # cfdisk changed a disk
    # A program that needs the terminal, and what to do after it (yoi_installer.screen).
    command: tuple[list[str], Callable[[], None]] | None = None
    no_free_space: str = ""             # the reason, for the chosen disk
    settings: Settings = field(default_factory=Settings)
    cursor: int = 0                     # index in ENTRIES
    prompt: Choice | TextInput | None = None
    message: str = ""
    message_style: str = "dim"
    done: bool = False
    failed: bool = False                # an installation was tried from this menu
    plan: InstallPlan | None = None
    # A slow action in the background: (text, start, result, what to do with it).
    job: tuple[str, float, list, Callable] | None = None

    def _background(self, text: str, work: Callable, done: Callable) -> None:
        result: list = []

        def target():
            try:
                result.append(work())
            except Exception:       # it failed: as if it had found nothing
                result.append(None)
        self.message = ""
        self.job = (text, time.monotonic(), result, done)
        threading.Thread(target=target, daemon=True).start()

    def poll(self) -> None:
        """Called before each repaint: takes the result of the background action."""
        if self.job and self.job[2]:
            _, _, result, done = self.job
            self.job = None
            done(result[0])

    def _offline(self) -> bool:
        # The desktop comes from the yoiCore binhost: it needs Internet.
        return not self.network_status().startswith("connected")

    def _desktop(self) -> str:
        # Asked each time: a cable can take a few seconds after the start.
        return "none" if self._offline() else self.settings.desktop

    def __post_init__(self):
        self.settings.firmware = self.firmware
        if len(self.disks) == 1:
            self.settings.disk = self.disks[0].path

    # -- keys -------------------------------------------------------------------------------
    def handle(self, key: str) -> None:
        """Keys: up, down, pgup, pgdn, home, end, enter, esc, backspace, or one character."""
        if self.done:
            return
        if self.job:
            if key == "esc":        # its result will be ignored
                self.job = None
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
                if c.on_esc:
                    c.on_esc()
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
        security = {}

        def search(again=False):
            self._background("Looking for Wi-Fi networks", lambda: wifi.scan(iface, again), show)

        def show(networks):
            security.update(networks)
            self._choose("Wi-Fi network" if networks else "No Wi-Fi network found",
                         [(n, f"{n} (open)" if sec == "open" else n) for n, sec in networks]
                         + [(HIDDEN, "[Hidden network]"), (AGAIN, "[Search again]")], None, pick)

        def connect(ssid, password):
            def work():
                if not wifi.connect(iface, ssid, password):
                    return None
                # Here and not in done(): Esc leaves the connection, and skips done().
                self.settings.wifi, self.settings.wifi_hidden = (ssid, password), ssid not in security
                return "ok" if wifi.wait_online(self.network_status) else "no address"

            def done(state):
                if not state:
                    self.message = f"Cannot connect to {ssid}." + (" Wrong password?" if password else "")
                    self.message_style = "warn"
                    if password:
                        ask(ssid)
                    return
                self.message, self.message_style = f"Connected to {ssid}.", "ok"
                if state != "ok":
                    self.message = f"Connected to {ssid}, but it gives no address: restart the router?"
                    self.message_style = "warn"
            self.prompt = None
            self._background(f"Connecting to {ssid}", work, done)

        def ask(ssid):
            def entered(password):
                if not password and ssid not in security:
                    return connect(ssid, None)      # hidden and open
                if not 8 <= len(password) <= 63:
                    return "From 8 to 63 characters."
                connect(ssid, password)
                return None
            self.prompt = TextInput(f"Password of {ssid}", "Wi-Fi password.", entered, secret=True)

        def named(ssid):
            if not 1 <= len(ssid.encode()) <= 32:
                return "From 1 to 32 characters."
            pick(ssid)
            return None

        def pick(ssid):
            if ssid == AGAIN:
                search(again=True)
            elif ssid == HIDDEN:
                self.prompt = TextInput("Name of the hidden network", "Exactly as in the router.", named)
            elif ssid not in security:
                ask(ssid)
            elif security[ssid] == "open":
                connect(ssid, None)
            elif security[ssid] == "psk":
                ask(ssid)
            else:
                self.message = f"{ssid}: networks with a user name are not supported here."
        search()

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
        old = [name for name, value in (("root", s.root_password), ("user", s.user_password),
                                        ("encryption", s.encryption_password)) if value]
        if old:
            s.root_password = s.user_password = s.encryption_password = None
            self.message = f"Layout changed: enter the passwords again ({', '.join(old)})."

    def _open_locale(self):
        self._choose("Language", [(lc, lc) for lc in locales()], self.settings.locale,
                     self._set("locale"))

    def _open_timezone(self):
        zones = dict.fromkeys(TIMEZONES + sorted(available_timezones()))
        self._choose("Timezone", [(z, z) for z in zones], self.settings.timezone, self._set("timezone"))

    def _open_disk(self):
        if not self.disks:
            self.message, self.message_style = "No suitable disk (16 GiB or more).", "warn"
            return
        s = self.settings

        def pick(path):
            free = self.free_space(path)
            self.no_free_space = free if isinstance(free, str) else ""

            def use(v):
                if v == "free" and self.no_free_space:
                    ask()
                elif v == "manual":
                    self._manual(path, s.manual if s.disk == path else None)
                else:
                    s.disk, s.free, s.manual = path, free if v == "free" else None, None
            options = [("erase", "Erase the whole disk (ALL ITS DATA IS LOST)"),
                       ("free", "Dual or triple boot: " + (
                           "not possible now" if self.no_free_space else
                           f"keep the other systems, {free.size_gib:.1f} GiB of free space for yoiCore")),
                       ("manual", "Manual partitioning: make and choose the partitions yourself")]

            def ask():
                # Esc here changes nothing: it must not turn "free space" into "erase".
                self._choose(f"Use of {path}", options, "erase" if s.disk != path else
                             "free" if s.free else "manual" if s.manual else "erase", use)
                self.prompt.help = (f"Dual or triple boot: {self.no_free_space}" if self.no_free_space else
                                    "Dual or triple boot: Windows and the other Linux systems stay, and the "
                                    "menu at each start offers them all.")
            ask()
        self._choose("Disk", [(d.path, f"{d.path}  {d.label()}") for d in self.disks], s.disk, pick)

    def _manual(self, path, before: Manual | None, current=CFDISK):
        """The partitions of a disk: what each one is for, and cfdisk to change them (C156)."""
        s = self.settings
        m = self.partitions(path)
        if before and before.table == m.table:
            m = replace(m, uses=before.uses, keep=before.keep)

        def changed():
            if self.partitions(path).table != m.table:
                self.partitioned = True
                if s.disk == path:      # what was chosen is no longer there
                    s.disk = s.free = s.manual = None
            self._manual(path, m)

        def done():
            s.disk, s.free, s.manual = path, None, m
            if why := m.problem(s.firmware, self._need_boot()):
                self.message, self.message_style = f"{path}: {why}.", "warn"

        def pick(v):
            self.message = ""
            if v == CFDISK:
                self.command = ["cfdisk", path], changed
            elif v == DONE:
                done()
            else:
                self._use_of(path, m, next(p for p in m.parts if p.node == v))
        mounts = {node: mount for mount, node in m.uses.items()}
        need = ["/ (16 GiB, more for a desktop)"]
        if s.firmware == "uefi":
            need.append("/boot/efi (512 MiB, type EFI System)")
        elif m.label != "dos":
            need.append("1 MiB of type BIOS boot, without a use")
        if why := self._need_boot():
            need.append(f"/boot (1 GiB, for {why})")
        self._choose(f"Partitions of {path}", [
            (CFDISK, "[Change partitions]"),
            *((p.node, f"{p.label()} {mounts.get(p.node, '-')}") for p in m.parts),
            (DONE, "[Done]")], current, pick)
        self.prompt.help = (
            f"Needed: {'; '.join(need)}. If you want: /home, swap.\n"
            "[Change partitions] opens cfdisk: it writes on the disk when you choose Write there. "
            "Choose a partition to say what it is for: nothing is formatted before Install.")

    def _use_of(self, path, m: Manual, p: Partition):
        names = {"/": "the system", "/boot": "start files", "/boot/efi": "EFI system", "/home": "your files",
                 "swap": "memory on disk"}
        options = [("", "Leave it alone")]
        for mount in MOUNTS:
            if p.fstype in KEEP.get(mount, ()) and (mount != "/boot/efi" or p.is_esp):
                options.append((f"{mount} keep", f"{mount}, keep its files ({names[mount]})"))
            options.append((mount, f"{mount}, FORMAT it ({names[mount]})"))
        now = next((mount for mount, node in m.uses.items() if node == p.node), "")

        def pick(v):
            mount, _, keep = v.partition(" ")
            uses = {k: node for k, node in m.uses.items() if node != p.node and k != mount}
            if mount:
                uses[mount] = p.node
            self._manual(path, replace(m, uses=uses, keep=(m.keep & uses.keys()) - {mount}
                                       | ({mount} if keep else set())), p.node)
        self._choose(f"Use of {p.node}", options, now + " keep" if now in m.keep else now, pick)
        self.prompt.help = (f"Now on it: {p.fstype or 'nothing known'}"
                            + (f", named {p.name}" if p.name else "") + ".")
        self.prompt.on_esc = lambda: self._manual(path, m, p.node)

    def _need_boot(self) -> str:
        s = self.settings
        return InstallPlan("", filesystem=s.filesystem, encryption_password=s.encryption_password).need_boot()

    def _open_filesystem(self):
        self._choose("Filesystem", [("btrfs", "btrfs (recommended: can undo an update)"),
                                    ("ext4", "ext4")],
                     self.settings.filesystem, self._set("filesystem"))

    def _open_encryption(self):
        def pick(v):
            if v == "no":
                self.settings.encryption_password = None
            else:
                self._password_pair("Encryption password", self._set("encryption_password"),
                                    lambda pw: InstallPlan(disk="/dev/x", encryption_password=pw,
                                                           user=User("x", password="x")).validate())
        self._choose("Disk encryption", [("no", "No (default)"), ("yes", "Yes, with a password")],
                     "yes" if self.settings.encryption_password else "no", pick)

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

    def _password_pair(self, title, store, check=lambda v: None):
        def first(v):
            if not v:
                return "Type a password."
            try:
                check(v)
            except PlanError as exc:
                return str(exc)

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
            if _taken(v):
                return f"The system itself uses the name {v}: choose another one."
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
        warning = (" NO DESKTOP: there is no Internet connection."
                   if self.settings.desktop != "none" and plan.desktop == "none" else "")
        action = (f"install in {plan.free.size_gib:.1f} GiB of free space of {plan.disk} and keep its "
                  f"{len(plan.free.kept)} partitions" if plan.free else
                  f"FORMAT {', '.join(plan.manual.formatted().values())} and install" if plan.manual else f"ERASE {plan.disk} and install")
        self.prompt = TextInput("Install", f"Type YES to {action}.{warning}", confirm)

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
        kw = dict(disk=s.disk, filesystem=s.filesystem, encryption_password=s.encryption_password,
                  firmware=s.firmware, free=s.free, manual=s.manual,
                  hostname=s.hostname, timezone=s.timezone, locale=s.locale, keymap=s.keymap,
                  user=User(s.user_name, password=s.user_password, sudo=True),
                  root_password=s.root_password, desktop=self._desktop(), wifi=s.wifi,
                  wifi_hidden=s.wifi_hidden)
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
            "disk": f"{s.disk} (free space)" if s.free else f"{s.disk} (manual)" if s.manual else s.disk or "not set",
            "filesystem": s.filesystem,
            "encryption": "yes" if s.encryption_password else "no",
            "bootloader": f"GRUB ({s.firmware.upper()})",
            "hostname": s.hostname,
            "root": "set" if s.root_password else "locked",
            "user": f"{s.user_name} (sudo)" if s.user_name and s.user_password else "not set",
            "ssh": "enabled" if s.ssh else "disabled",
            "desktop": s.desktop if self._desktop() == s.desktop else f"none ({s.desktop} needs Internet)",
        }.get(key, "")

    def info(self, key: str) -> list[tuple[str, str]]:
        """Lines of the Info panel for a menu entry: (text, style)."""
        label = dict(ENTRIES)[key]
        if key == "install":
            missing = self.missing()
            if missing:
                return [("Not ready. Set first:", "warn")] + [(f"  - {m}", "warn") for m in missing]
            try:
                summary = self.build_plan().summary()
            except PlanError as exc:    # BIOS bootloader chosen after the free space
                return [(str(exc), "warn")]
            lines = [("Ready. Summary:", "ok"), ("", "text")]
            lines += [(line, "text") for line in summary.splitlines()]
            if self._offline():
                lines += [("", "text"), ("No Internet: NO DESKTOP will be installed, only a text console.", "warn"),
                          ("See Internet connection, the first entry.", "warn")]
            elif self.settings.wifi is None and (iface := self.wifi_adapter()) and iface in self.network_status():
                # The installer was started again: the password is gone.
                lines += [("", "text"), ("Choose your Wi-Fi again under Internet connection, or the new system "
                                         "will not know it.", "warn")]
            return lines
        if key == "abort":
            if self.failed:
                return [("Leave the installer. The last attempt may already have changed the disk.", "warn")]
            if self.partitioned:
                return [("Leave the installer. The changes written with cfdisk stay.", "warn")]
            return [("Leave the installer. Nothing has been written to disk.", "text")]
        lines = [(f"{label}: {self.value(key)}", "text"), ("", "text")]
        if key == "disk":
            for d in self.disks:
                mark = "*" if d.path == self.settings.disk else " "
                lines.append((f"{mark} {d.path}  {d.label()}", "dim"))
            if self.settings.free:
                lines += [("", "text"), ("Kept as they are:", "dim"),
                          *((f"  {p}", "dim") for p in self.settings.free.kept)]
            elif m := self.settings.manual:
                lines += [("", "text"), *((f"  {m.uses[x]}  {x}{', kept' if x in m.keep else ', FORMATTED'}", "dim")
                                          for x in MOUNTS if x in m.uses)]
            else:
                lines += [("", "text"), ("The whole disk is ERASED and used (GPT): BIOS boot, EFI system "
                                         "partition, root.", "dim"), ("", "text"),
                          (f"Dual boot: not possible now. {self.no_free_space}"
                           if self.no_free_space else
                           "Dual or triple boot, or manual partitioning: press Enter and choose this disk.", "dim")]
        elif key == "network":
            lines.append(("Needed for the desktop only: the base system is on this medium.", "dim"))
            if self._offline():
                lines += [("", "text"), ("Cable: plug it in and wait a few seconds.", "dim"),
                          ("Wi-Fi: press Enter, then wait a few seconds.", "dim")]
        elif key == "encryption":
            lines += [("Nobody can read a stolen computer's files without the password.", "dim"),
                      ("It is asked at each start, with the layout chosen above.", "dim"),
                      ("If you forget it, the files are lost: nobody can recover them.", "warn")]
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
        if key in REQUIRED and self.value(key) == "not set":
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
            # An 80x25 console has no room for the blank lines.
            menu = MENU if len(MENU) <= bottom - top + 1 else ENTRIES
            for row, m in enumerate(menu):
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
        if self.job:
            waited = int(time.monotonic() - self.job[1])
            ops.append(Op(height - 2, 2, f"{self.job[0]}... {waited} s   (Esc: stop waiting)", "ok"))
        elif self.message:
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
                    *((line, "dim") for line in p.help.splitlines()), *([("", "text")] if p.help else ()),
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


def _taken(name: str) -> bool:
    """useradd would refuse it, after the disk is erased."""
    for find in (pwd.getpwnam, grp.getgrnam):
        try:
            find(name)
            return True
        except KeyError:
            pass
    return False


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
