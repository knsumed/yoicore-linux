# Publishing the ISO and the binhost

Architecture C54. Builds are published as releases of the development
repository itself, `knsumed/yoicore-linux`, which is public since 2026-12-20.
The image chain uses GitHub's built-in token (`permissions: contents: write`):
**no secret to create**.

The recipes that installed systems sync from are the branch `recipes`, made by
`.github/workflows/recipes.yml` at each push to `main` that touches
`repo/yoicore` (`pipeline/publish-recipes.sh`, architecture C66). The branch is
one commit that each run replaces by a force-push: never work on it. By hand:
`gh workflow run recipes.yml -R knsumed/yoicore-linux`.

The repository holds two kinds of release:

- **`iso-<date>`**. It starts as a pre-release; the workflow `install-test`
  marks it latest once all its tests pass (C103). It contains
  `yoicore-<date>-x86_64.iso`, `SHA256SUMS`, and `SHA256SUMS.asc` once builds
  are signed.
- **`packages`, `packages-2` … `packages-28`**. This is the binhost: every
  binpkg under a flat name (`tools/binhost_flat.py`). A release holds at most
  1000 files, so the binpkgs are spread over these shards, each with its own
  `Packages` index (`tools/binhost_shards.py`). The installer downloads the
  advina desktop from them, and installed systems use them for updates;
  `config/client/etc/portage/binrepos.conf` lists every shard, and Portage
  and yoi read them all.

The image chain (`.github/workflows/images.yml`, `pipeline/publish-release.sh`)
publishes only an ISO that booted in BIOS and UEFI and is under 2 GiB (the
limit for a GitHub release asset).

The binpkg chain (`.github/workflows/binpkgs.yml`,
`tests/ci/images-step.sh sets`) builds the package sets, in the order of the
roadmap table, one time-boxed step after another. Each step starts from the
stage3, takes what earlier steps published from the binhost, builds the next
sets and publishes (`pipeline/publish-binhost.sh`). Several chains can
build ranges of the sets at once (inputs `from` and `to`, an empty `chain`);
they publish one at a time, under the tag `binhost-lock`. A lock left by a
finished run is removed by the next publisher. All chains merge into
the binhost: a package replaces the one with the same name and slot, and
packages a build does not have are kept. Start it with:

```
gh workflow run binpkgs.yml -R knsumed/yoicore-linux
```

(defaults: the current stage3, from the first set). A set that alone takes
longer than a whole step is skipped. The result of each set is in the
step's log artifact (`sets-result.txt`: set name and emerge's exit code).

`from` also takes a list of packages (`cat/pkg cat/pkg:slot …`). When a list
runs out of time and `max_steps` is not 1, the next step builds the same list
again with the compiler cache of the step before (architecture C61). A run can
end in success although packages failed: read the published indexes and the
`failed` logs, not only the conclusion.

Two checks of what is published, both on the concatenated `Packages` indexes:
`tools/binhost_deps.py --repo repo/yoicore` (can everything be installed from
binaries, C60; were the USE flags changed since the build) and
`tools/binhost_links.py` (undeclared libraries, C59; libraries that no
published package has any more).

The website is `site/`: a few static pages, one stylesheet, no build step. It
is at `https://yoicore.pages.dev` (Cloudflare Pages, project `yoicore`), where
`site/_worker.js` serves the files of the branch `main` from GitHub: a push
changes the site within ten minutes. Only a change of `_worker.js` itself needs
a deployment. The front page reads the latest release from the GitHub API, so
a new ISO needs no change. The figures of `site/benchmarks.html` are typed by
hand; the page says how they were measured. Everything here is free and needs
no payment method.

## Signing

Without the maintainer's keys (`docs/signing.md`) builds are **unsigned**:
the ISO has no `SHA256SUMS.asc`, the installer then checks only
`SHA256SUMS`, and the installed system takes binpkgs without signatures
(`verify-signature = false`, `-binpkg-request-signature`, written by
`pipeline/make-iso.sh`), trusting HTTPS to GitHub and the index checksums.
Adding the `YOI_SUBKEYS` and `YOI_KEY_PASSPHRASE` secrets makes the next
build signed, with signature checks back on, and nothing else to change.

With the same secrets `pipeline/publish-binhost.sh` signs the package lists
(`Packages.asc`, architecture C75). The publish steps of `binpkgs.yml`,
`images.yml` and `sign-binhost.yml` pass it the secrets; it keeps them out of
the environment of the programs it starts, unlocks the key in memory
(`/dev/shm`) for the seconds that signing takes, and checks each signature
against the public key in `sec-keys/openpgp-keys-yoicore` before it uploads
anything. The first run with the secrets replaces and signs the lists of all
releases. Without the secrets nothing is signed, and a list that changes loses
its signature: systems with yoi 0.2 that saw a signed one then refuse it, so never
publish to the public binhost without them again. Since 0.2.0-r3 yoi refuses
every release without a signature.

`Packages.sums` in the release `packages` lists the SHA256 of every list, for
yoi 2 only. It says `being replaced` while a publisher works, and after one
that died there; the next one writes it again. `Packages.tar.zst` beside it
holds all lists and signatures, so that a full `yoi refresh` is one download
(C85); without it yoi asks every release. The first publish with C85 replaces
every list once, because each entry gets its description (`DESC`).

Optional: to publish elsewhere, set the variable `RELEASES_REPO`
(`owner/name`) and the secret `RELEASES_TOKEN` (Contents: write on it), and
change the URLs in `binrepos.conf` and `site/`.

## Check

- The image chain step that makes the ISO logs
  `published: https://github.com/knsumed/yoicore-linux/releases/tag/iso-<date>`.
- `curl -sL https://github.com/knsumed/yoicore-linux/releases/download/packages/Packages | head`
  prints the index header (same for `packages-2` … once they hold binpkgs).
- `gpgv --keyring KEYS Packages.asc Packages`, on the two files of a release,
  prints `Good signature` (KEYS: `gpg --dearmor` of the public key).
- `yoi refresh` on an installed system counts the packages of every shard.
- On an installed system, `emerge --getbinpkgonly --pretend @yoicore-desktop`
  resolves from the binhost.
- `git ls-remote https://github.com/knsumed/yoicore-linux recipes` prints one
  line, and the commit message of that branch names the commit of `main` it
  was made from.
- `https://yoicore.pages.dev` shows the release's file name, size and SHA-256;
  `/install`, `/packages`, `/benchmarks` and `/about` open.
