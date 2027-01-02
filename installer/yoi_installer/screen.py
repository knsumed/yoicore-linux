# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""curses front-end of the installer hub (yoi_installer.hub).

Colors: shades of gray.  On terminals with 256 colors, from the xterm
gray ramp: bars 238 (#444444), selection 250 (#bcbcbc) with near-black
text 233, headings and borders 250, secondary text 244 (#808080).  On the
Linux console (8 colors): black on white (light gray) bars, white text.
Yellow is kept only for warnings (required entries, errors).
"""

from __future__ import annotations

import curses
import os
import subprocess

from yoi_installer.hub import Hub

# xterm-256 gray ramp (232 = darkest ... 255 = lightest)
BAR_BG_256, LIGHT_256, DARK_256, MID_256 = 238, 250, 233, 244

_KEYS = {
    curses.KEY_UP: "up", curses.KEY_DOWN: "down", curses.KEY_PPAGE: "pgup",
    curses.KEY_NPAGE: "pgdn", curses.KEY_HOME: "home", curses.KEY_END: "end",
    curses.KEY_ENTER: "enter", 10: "enter", 13: "enter", 27: "esc",
    curses.KEY_BACKSPACE: "backspace", 127: "backspace", 8: "backspace",
}


def key_name(code) -> str | None:
    """curses get_wch() result -> hub key name."""
    if isinstance(code, str):
        if code in ("\n", "\r"):
            return "enter"
        if code == "\x1b":
            return "esc"
        if code in ("\x7f", "\b"):
            return "backspace"
        return code if code.isprintable() else None
    return _KEYS.get(code)


def init_styles() -> dict[str, int]:
    curses.start_color()
    try:
        curses.use_default_colors()
        bg = -1
    except curses.error:
        bg = curses.COLOR_BLACK
    white, black, yellow = curses.COLOR_WHITE, curses.COLOR_BLACK, curses.COLOR_YELLOW
    if curses.COLORS >= 256:
        pairs = {
            "bar": (255, BAR_BG_256), "sel": (DARK_256, LIGHT_256),
            "accent": (LIGHT_256, bg), "mid": (MID_256, bg),
        }
    else:
        pairs = {
            "bar": (black, white), "sel": (black, white),
            "accent": (white, bg), "mid": (white, bg),
        }
    pairs["warn"] = (yellow, bg)
    pairs["text"] = (-1 if bg == -1 else white, bg)
    ids = {}
    for i, (name, (fg, b)) in enumerate(pairs.items(), start=1):
        curses.init_pair(i, fg, b)
        ids[name] = curses.color_pair(i)
    return {
        "title": ids["bar"] | curses.A_BOLD,
        "footer": ids["bar"],
        "selected": ids["sel"] | curses.A_BOLD,
        "heading": ids["accent"] | curses.A_BOLD,
        "border": ids["mid"],
        "panel_title": ids["accent"] | curses.A_BOLD,
        "ok": ids["accent"] | curses.A_BOLD,
        "input": ids["accent"] | curses.A_BOLD,
        "warn": ids["warn"] | curses.A_BOLD,
        "text": ids["text"],
        "dim": ids["mid"] if curses.COLORS >= 256 else ids["text"] | curses.A_DIM,
    }


def paint(win, hub: Hub, styles: dict[str, int]) -> None:
    height, width = win.getmaxyx()
    # Every cell is written on every frame (blank rows included), so nothing
    # from a previous screen can survive whatever the terminal optimisations.
    blank = " " * (width - 1)
    for y in range(height):
        try:
            win.addstr(y, 0, blank, styles["text"])
        except curses.error:
            pass
    for op in hub.draw(width, height):
        if op.y >= height or op.x >= width:
            continue
        try:
            win.addnstr(op.y, op.x, op.text, width - op.x, styles.get(op.style, 0))
        except curses.error:
            pass  # writing the bottom-right cell raises; the text is drawn anyway
    win.refresh()


def _loop(win, hub: Hub) -> None:
    curses.curs_set(0)
    styles = init_styles()
    win.keypad(True)
    # No hardware scrolling/insert-line optimisation: the screen is small and
    # some terminals (serial consoles, emulators) handle those sequences badly.
    win.idlok(False)
    win.idcok(False)
    win.timeout(300)        # repaint without a key: a cable or Wi-Fi may come up
    while not hub.done:
        hub.poll()
        paint(win, hub, styles)
        try:
            code = win.get_wch()
        except curses.error:
            continue
        # Something else may have written on this console: draw everything again
        # for a new size, Ctrl+L and each new screen.
        if code in (curses.KEY_RESIZE, "\x0c", "\n", "\r", "\x1b"):
            win.clearok(True)
        if code == curses.KEY_RESIZE:
            continue
        name = key_name(code)
        if name:
            hub.handle(name)
        if hub.command:
            argv, done = hub.command
            hub.command = None
            curses.endwin()
            subprocess.run(argv, check=False)
            win.clearok(True)
            curses.flushinp()
            done()


def run_curses(hub: Hub) -> None:
    os.environ.setdefault("ESCDELAY", "25")  # Esc reacts at once
    curses.wrapper(_loop, hub)
