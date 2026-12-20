# Publishing the ISO and the binhost

Architecture C54. Builds are published to a separate **public** repository,
`knsumed/yoicore-releases`. The development repository stays private.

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
limit for a GitHub release asset). Until the secret below exists, the step
prints "nothing published" and does nothing.

The download page lives at `site/index.html`, served by Cloudflare Pages
(project `yoicore`, so the address is `https://yoicore.pages.dev`). It reads
the latest release from the GitHub API, so the page never needs redeploying
for a new ISO. Everything here is free and needs no payment method.

## One-time setup

1. **Repository.** Create the public repository `yoicore-releases` with a
   README, so that it has a first commit, which releases need.
2. **Token.** Go to github.com, then Settings, Developer settings,
   Fine-grained tokens, Generate new token.
   - Repository access: only `knsumed/yoicore-releases`.
   - Permissions: Contents, Read and write.
   - Expiration: up to one year; renew it every year.
3. **Secret.** In `knsumed/yoicore-linux`, go to Settings, Secrets and
   variables, Actions, New repository secret. Name it `RELEASES_TOKEN` and
   paste the token as its value.
4. Optional: if the repository has another name or owner, add the
   variable `RELEASES_REPO` (`owner/name`). Also change the URLs in
   `binrepos.conf` and `site/index.html` to match.

## Check

- The image chain step that makes the ISO logs
  `published: https://github.com/knsumed/yoicore-releases/releases/tag/iso-<date>`.
- `curl -sL https://github.com/knsumed/yoicore-releases/releases/download/packages/Packages | head`
  prints the index header.
- On an installed system, `emerge --getbinpkgonly --pretend @yoicore-desktop`
  resolves from the binhost.
- `https://yoicore.pages.dev` shows the release's file name, size and SHA-256.
