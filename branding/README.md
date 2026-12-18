# yoiCore-linux branding

| File | What | Notes |
|---|---|---|
| `yoi-logo.png` | the logo | maintainer's file, kept byte-identical; do not edit |
| `yoi-ascii-source.jpg` | source picture of the terminal logo | maintainer's file, kept as is |
| `yoi-ascii.txt` | terminal logo, plain ASCII (42 × 24) | generated from `yoi-ascii-source.jpg`, gray in use |
| `yoi-ascii.ans` | same, gray (256-color gray 250, `#bcbcbc`) | `cat` it in a terminal |

The live ISO prints `yoi-ascii.ans` before the installer starts
(`pipeline/make-iso.sh`). License of the artwork: to be decided
(architecture §17).
