# yoiCore-linux branding

| File | What | Notes |
|---|---|---|
| `yoicore.svg` | **the logo** since 2026-12-29: the Eye of Ra | drawn for yoiCore at the maintainer's request, not traced from a picture; `fill` sets its colour |
| `yoicore-app.svg` | the logo on a dark rounded square | the icon `yoicore` of menus, panels and password windows: visible in light themes too |
| `yoicore-icon.png` | the logo in white on a black square, 512 × 512 | for the README and other pages |
| `yoicore-wallpaper.png` | the logo on black, 3840 × 2160 | in the wallpaper list of KDE Plasma and GNOME |
| `yoicore.txt`, `yoicore.ans` | the logo for a terminal, in ASCII characters (`.ans`: white) | the live ISO prints it; the same drawing is in our `app-misc/fastfetch` |
| `yoi-logo.png` | the logo of the package manager | maintainer's file, kept byte-identical; do not edit |
| `yoi-logo-transparent.png` | the logo without its white background (931 × 645, RGBA) | made from `yoi-logo.png` at the maintainer's request (see `mockups.md`) |
| `yoi-ascii-source.jpg` | source picture of the terminal logo | maintainer's file, kept as is |
| `yoi-ascii.txt` | terminal logo, plain ASCII (42 × 24) | generated from `yoi-ascii-source.jpg`, gray in use |
| `yoi-ascii.ans` | same, gray (256-color gray 250, `#bcbcbc`) | `cat` it in a terminal |
| `grub/` | GRUB theme (`theme.txt`), DejaVu `.pf2` fonts, grey pixmaps, example `grub-*.cfg` | new, see `mockups.md`; `logo.png` is the logo, 248 × 234 |
| `fastfetch/config.jsonc` | fastfetch config, grey text; the logo, normal and small (`fastfetch --logo small`), built into our `app-misc/fastfetch` | see `mockups.md` |
| `kde/` | the global theme "yoiCore" of KDE Plasma: colours (Breeze Dark in black, grey and white, LGPL-2.0-or-later), wallpaper | the default look for who has not chosen one |
| `gnome/` | the wallpaper of GNOME, Cinnamon and MATE | default, same rule |
| `login/` | the login screen of SDDM for desktops without one of their own (LXQt), the picture and the dark look of LightDM (Cinnamon, MATE, XFCE, Budgie) | a user's files in `/etc` win over them |
| `mockups.md`, `mockups/*.png` | mockups of GRUB and fastfetch | GRUB images are real GRUB-in-QEMU renders; fastfetch is a mockup |

The live ISO prints `yoicore.ans` before the installer starts
(`pipeline/make-iso.sh`).

**License of the artwork** (all files in this directory): © the yoiCore-linux
maintainer, [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/)
(architecture C31). The rest of the repository is GPL-2.0.
