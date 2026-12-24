# yoiCore-linux branding

| File | What | Notes |
|---|---|---|
| `yoi-logo.png` | the logo | maintainer's file, kept byte-identical; do not edit |
| `yoi-logo-transparent.png` | the logo without its white background (931 × 645, RGBA) | made from `yoi-logo.png` at the maintainer's request; used by GRUB (see `mockups.md`) |
| `yoi-ascii-source.jpg` | source picture of the terminal logo | maintainer's file, kept as is |
| `yoi-ascii.txt` | terminal logo, plain ASCII (42 × 24) | generated from `yoi-ascii-source.jpg`, gray in use |
| `yoi-ascii.ans` | same, gray (256-color gray 250, `#bcbcbc`) | `cat` it in a terminal |
| `grub/` | GRUB theme (`theme.txt`), DejaVu `.pf2` fonts, grey pixmaps, example `grub-*.cfg` | new, see `mockups.md`; `yoi-logo-grub.png` is a resized copy of `yoi-logo-transparent.png` |
| `fastfetch/config.jsonc` | fastfetch config, grey text; the logo is the one of Linux From Scratch, normal and small (`fastfetch --logo small`), built into our `app-misc/fastfetch` | see `mockups.md` |
| `mockups.md`, `mockups/*.png` | mockups of GRUB and fastfetch | GRUB images are real GRUB-in-QEMU renders; fastfetch is a mockup |

The live ISO prints `yoi-ascii.ans` before the installer starts
(`pipeline/make-iso.sh`).

**License of the artwork** (all files in this directory): © the yoiCore-linux
maintainer, [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/)
(architecture C31). The rest of the repository is GPL-2.0.
