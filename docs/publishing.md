# Publishing the ISO and the binhost

Architecture C54. Builds are published as releases of the development
repository itself, `knsumed/yoicore-linux`, which is public since 2026-12-20.
The image chain uses GitHub's built-in token (`permissions: contents: write`):
**no secret to create**.

The repository holds two kinds of release:

- **`iso-<date>`**, marked latest. It contains
  `yoicore-<date>-x86_64.iso`, `SHA256SUMS`, and `SHA256SUMS.asc` once builds
  are signed.
- **`packages`**. This is the binhost: every binpkg under a flat name, plus
  the `Packages` index (`tools/binhost_flat.py`). The installer downloads
  the advina desktop from it, and installed systems use it for updates
  (`config/client/etc/portage/binrepos.conf`).

The image chain (`.github/workflows/images.yml`, `pipeline/publish-release.sh`)
publishes only an ISO that booted in BIOS and UEFI and is under 2 GiB (the
limit for a GitHub release asset).

The download page lives at `site/index.html`, served by Cloudflare Pages
(project `yoicore`, so the address is `https://yoicore.pages.dev`). It reads
the latest release from the GitHub API, so the page never needs redeploying
for a new ISO. Everything here is free and needs no payment method.

## Signing

Without the maintainer's keys (`docs/signing.md`) builds are **unsigned**:
the ISO has no `SHA256SUMS.asc`, the installer then checks only
`SHA256SUMS`, and the installed system takes binpkgs without signatures
(`verify-signature = false`, `-binpkg-request-signature`, written by
`pipeline/make-iso.sh`), trusting HTTPS to GitHub and the index checksums.
Adding the `YOI_SUBKEYS` and `YOI_KEY_PASSPHRASE` secrets makes the next
build signed, with signature checks back on, and nothing else to change.

Optional: to publish elsewhere, set the variable `RELEASES_REPO`
(`owner/name`) and the secret `RELEASES_TOKEN` (Contents: write on it), and
change the URLs in `binrepos.conf` and `site/index.html`.

## Check

- The image chain step that makes the ISO logs
  `published: https://github.com/knsumed/yoicore-linux/releases/tag/iso-<date>`.
- `curl -sL https://github.com/knsumed/yoicore-linux/releases/download/packages/Packages | head`
  prints the index header.
- On an installed system, `emerge --getbinpkgonly --pretend @yoicore-desktop`
  resolves from the binhost.
- `https://yoicore.pages.dev` shows the release's file name, size and SHA-256.
