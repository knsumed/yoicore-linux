# Boot menu and fastfetch mockups

Grey only (palette: background `#0f1012`, panel `#1e2024`, border and
selection bar `#3a3d42`, text `#bcbcbc`, dim `#8a8d92`, selected text
`#e6e6e6`). Artwork: CC BY-SA 4.0.

## GRUB theme (`grub/`)

| File | Role |
|---|---|
| `theme.txt` | gfxmenu theme, percent layout (logo, title, centred menu box, countdown, help line) |
| `grub-installed.cfg` | menu of an installed system: `yoiCore-linux`, `(advanced options)`, `UEFI firmware settings` |
| `grub-live.cfg` | live ISO `grub.cfg`, used as is by `pipeline/make-iso.sh` (`@LABEL@` replaced by the volume label) |
| `dejavu-*.pf2` | DejaVu Sans 16, Sans Bold 22, Sans Mono 14, made with `grub-mkfont` |
| `menu_*.png`, `select_c.png` | generated 1-pixel grey box and selection-bar pixmaps |
| `logo.png` | 248 x 234: the Eye of Ra (`../yoicore.svg`), in place of the penguin of Linux From Scratch at the maintainer's request (2026-12-29). `grub-installed.png` shows it; the other pictures still show the penguin |

`yoi-logo-transparent.png` is `yoi-logo.png` with its white background made
transparent, at the maintainer's request (2026-12-18), by `tools/logo_cutout.py`: a flood fill from the
image border over near-white pixels only, so the white areas inside the drawing
stay; light anti-aliasing pixels on the edge get partial alpha; then cropped to
the drawing. Pixels of the drawing are not changed. `yoi-logo.png` itself is
untouched.

Images: `mockups/grub-installed.png`, `mockups/grub-live.png`.
**Real render** (`grub-installed.png`): test ISO built with `grub-mkrescue` (theme in
`/boot/grub/themes/yoicore/`, `gfxmode=1280x800`, `terminal_output gfxterm`),
booted in `qemu-system-x86_64` (TCG, `-vga std`, headless), `screendump` via
the QEMU monitor, converted with Pillow. The render used `timeout=600` so the
countdown stays on screen ("Booting in 571 seconds"); the shipped cfg files use
`timeout=5`. The menu entries do not boot anything (no kernel in the test ISO).

Installed system (done): `app-misc/yoicore-branding` installs the theme in
`/usr/share/grub/themes/yoicore/`, and `yoi-installer` appends
`GRUB_THEME` and `GRUB_GFXMODE` to `/etc/default/grub` before `grub-mkconfig`.

Live ISO (done, 2026-12-18): `pipeline/make-iso.sh` copies
`branding/grub/{theme.txt,*.png,*.pf2}` to `${iso}/boot/grub/themes/yoicore/`
and uses `grub-live.cfg` as `grub.cfg`. The menu goes to `gfxterm` (theme) and
to `serial` together; if the fonts cannot be loaded GRUB falls back to
`terminal_output console serial`. Check: a test ISO built with the same three
commands as `make-iso.sh` (no kernel), booted in QEMU with `-serial file:`:
`mockups/grub-live.png` is the screen (shipped `timeout=5`, screendump after
35 s), and the serial log holds both menu entries and the countdown.
Not tested: real hardware, UEFI boot (only BIOS in QEMU), a full ISO.

## fastfetch (`fastfetch/config.jsonc`)

Logo: the one of Linux From Scratch, at the maintainer's request (2026-12-24).
`app-misc/fastfetch` carries a patch that gives it to `ID=yoicore`, unchanged
from fastfetch's own `lfs` except that its black is dark grey (black does not
show on a black terminal). fastfetch has no small one, so ours is drawn after it
(`fastfetch --logo small`). Keys were checked against fastfetch 2.73.0
`doc/json_schema.json`.
Modules: title, separator, os, kernel, uptime, packages, shell, display, de,
wm, terminal, cpu, gpu, memory, disk, locale, plus a grey-only palette block.

Image: `mockups/fastfetch.png`, made before that with the yoi logo. **Not a real yoiCore run**: fastfetch 2.73.0
(release tarball, not installed) was run on an Ubuntu host with a copy of the
config in which every module is replaced by a `custom` module holding a
plausible yoiCore value (OS yoiCore-linux, kernel 6.18.4-yoicore, 812 packages,
COSMIC 1.12, cosmic-term...). Its ANSI output was turned into HTML and
screenshotted with Playwright (device scale 2) in a fake terminal window titled
"(mockup)". The logo, colours, layout and key widths are real fastfetch output.

## Untested

- GRUB on real hardware and real UEFI: native resolution, `gfxmode=1280x800`
  fallback, font loading from the installed `/boot/grub`, EFI `fwsetup` entry.
- Installed-system `grub.cfg` generation (`grub-mkconfig` / yoi tooling) with
  these entries; only static cfg files were rendered.
- Serial console menu in the live ISO with `gfxterm`.
- fastfetch module names, `packages` detection of `yoi`, `de`/`wm` for COSMIC
  and the values shown, on a real yoiCore system. The files are packaged
  (`app-misc/yoicore-branding`, built with real Portage) but not yet installed
  on a running system.
