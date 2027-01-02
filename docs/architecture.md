# yoiCore-linux — Architecture

| | |
|---|---|
| Status | **Draft v0.1**: design only; nothing below has been measured yet |
| Scope | MVP (3 months, one maintainer) |
| Governance | BDFL |
| License of this document | GPL-2.0, like the rest of the distribution's own code |

Normative words (**MUST**, **SHOULD**, **MAY**) follow RFC 2119.
Every number marked *(est.)* is an estimate. The pilot batch in
[`roadmap.md`](roadmap.md) replaces it with a measurement.

---

## 0. Reference versions

| Component | Reference | Notes |
|---|---|---|
| Bootstrap seed | Linux From Scratch, **SysV** edition, latest stable at milestone J1 | We use the SysV edition because the system uses OpenRC, not systemd. Only chapters 5–7 are used (see §4). |
| Ebuild format | Package Manager Specification (PMS), **EAPI 8** | We use EAPI 8 unless a newer EAPI is the Gentoo default when ebuilds are imported. |
| Package manager engine | Portage (`app-admin/yoi-engine`, C140), current stable | |
| Repository signing | GLEP 74 (Manifest files), verified by `gemato` | |
| Binary package format | GPKG (`BINPKG_FORMAT=gpkg`) | |

---

## 1. Context and goals

yoiCore-linux is a general-purpose desktop Linux distribution for end users,
currently a personal prototype. It is:

- **seeded** from Linux From Scratch: nothing comes from a third-party binary
  stage;
- **managed** by Portage, with Gentoo-compatible ebuilds, USE flags and
  repository format;
- **driven** by its own front-end, `yoi`;
- **branded** independently. Its lineage from LFS and Gentoo is documented,
  but it does not use their names or logos.

This document records the design in the order it was decided. The sections
describe the MVP plan; where a later decision changed it, the section says so
and names the decision (C-numbers, §16). The current state is in the
[README](../README.md) and in the changelog of the [roadmap](roadmap.md).

### 1.1 MVP scope

1. A hybrid live ISO (BIOS and UEFI).
2. A guided TUI installer.
3. Building packages from source with Portage, through `yoi`.
4. `yoi install`, `yoi remove`, `yoi update` and `yoi search`.
5. A reference set of **50–100 packages**. This produces a **console**
   system: see ADR-3.

### 1.2 Non-goals for the MVP

- A/B or atomic updates.
- Containers.
- A graphical stack or desktop environment (phase 2; done since: C37, C62, C63).
- Binary mirrors (a single self-hosted host only).
- Tooling for the hybrid "stable base / rolling desktop" policy. The policy
  is described, but every MVP package follows the "base" rules.
- Reproducibility guarantees. Reproducibility is measured, not enforced.

---

## 2. Decision records

### Conflicts between earlier decisions

The decisions taken before this document contain five conflicts. Each is
listed here because it constrains one of the ADRs.

| ID | Conflict | Resolution |
|---|---|---|
| **T1** | The toolchain is LLVM/Clang, but LFS bootstraps with GCC, and glibc is not officially buildable with Clang. | Clang is the default `CC`/`CXX`. GCC stays installed to build glibc, to bootstrap Clang, and as a fallback compiler. Recheck glibc's Clang support at J2. |
| **T2** | The repository keeps one version per package, but promises full compatibility with Gentoo overlays. | The promise is limited to **format** compatibility (PMS, eclasses, global USE flags). **Content** compatibility is not promised. `SLOT` metadata is left untouched, and an overlay MAY add other slots. An overlay that depends on a slot we do not ship will not resolve; this is documented. |
| **T3** | The goal is a desktop, but the MVP is limited to 50–100 packages and 60 GB. | The MVP is a console system. Qt, browsers and Rust are out of the MVP. |
| **T4** | Compiler flags are detected per CPU, but binary packages must be shareable. | Published binpkgs are built for the **x86-64-v2** baseline. Local source builds use the detected level. |
| **T5** | The test VM uses a thin-provisioned qcow2, which does not shrink when files are deleted. | The disk is attached with `discard=unmap` and `fstrim` runs after each cleanup. Two figures are measured: `df` in the guest and `qemu-img info` on the host. |

### ADR-1: `yoi` is a thin front-end over Portage

**Decision.** `yoi` is written in Python.

- Every action that changes the system calls `emerge` or `emaint` as a
  subprocess.
- The Portage Python API is used **read-only**, for `search` and for queries.
- `yoi` MUST NOT implement or import a dependency resolver: no
  `_emerge.depgraph`, and no resolver logic of its own.

**Rationale.**

- The Portage resolver is the hardest component to get right. Reimplementing
  it does not fit three months of work for one person.
- Calling the stable command-line interface isolates `yoi` from changes in
  Portage internals.

**Layers that `yoi` adds** (see §10):

- the CLI, its help and messages, and stable exit codes;
- the default policies (binary only, C101);
- flag configuration generated from CPU detection;
- an automatic fallback ladder when a build fails;
- disk-cleanup hooks.

**Verification.**

- Unit tests assert the exact `emerge` command line that each verb produces.
- A static test fails if any `yoi` module imports `_emerge.depgraph`,
  `_emerge.resolver` or `_emerge.create_depgraph_params`.

### ADR-2: One self-hosted binary host for the MVP, mirrors later

**Superseded by C54:** the binhost is a set of public GitHub releases.

**Decision.** The build machine serves its signed binpkgs as static files
over HTTP. In the MVP it is reachable only on the LAN or by the test VMs.
The file layout MUST stay copyable by a plain `rsync` (no server-side logic),
so that mirrors can be added later.

**Rationale.**

- The budget is 0 €.
- Packages are signed with GPG, so a mirror does not need to be trusted for
  integrity.
- Adding a mirror later takes one `rsync` pull and one entry in
  `binrepos.conf`. `binrepos.conf` already supports several entries with
  priorities.

**Accepted risk.** GPG proves integrity, not freshness. A malicious mirror
could serve old packages (rollback) or stop serving updates (freeze).
Mitigation after the MVP: a signed index with an expiry date.

### ADR-3: MVP scope versus three months

**Decision.**

- **In the MVP:** live ISO, TUI installer, builds from source, and
  `yoi install/remove/update/search`, on a console system.
- **Deferred:** A/B updates, containers, graphical stack,
  mirrors.

**Key enabler.** LFS is used **only as a seed**. Chapters 5–7 build the
cross toolchain and the temporary tools; we call the result "stage0". Portage
is installed inside the stage0 chroot, and Portage itself builds the final
system from our ebuilds. This replaces LFS chapter 8 and avoids compiling
everything twice. See §4.

**Fallback.** If running Portage from stage0 proves impractical, we build
LFS chapter 8 in full and then run `emerge --emptytree @system`. The build
time roughly doubles; this cost is known and budgeted in the roadmap.

### ADR-4: Minimal reproducibility for the MVP

**Decision.** The MVP applies the following controls:

- **Sources are locked by hash.** Manifest files already pin every source
  archive with BLAKE2B and SHA512. In addition, each binpkg records the
  commit of the ebuild repository it was built from.
- **Frozen build environment:**
  - `SOURCE_DATE_EPOCH` is set to the commit date of the ebuild repository;
  - `TZ=UTC`, `LC_ALL=C.UTF-8` and `umask 022`;
  - `PORTAGE_TMPDIR` is a fixed path;
  - builds run as the `portage` user (`userpriv`).
- **Absolute paths are neutralised**:
  `-ffile-prefix-map=${WORKDIR}=/usr/src/debug/${CATEGORY}/${PF}` is injected
  through `/etc/portage/bashrc`.
- **Fixed flags for published binpkgs:** `-march=x86-64-v2`, never `native`.
- **Measurement:** `tools/repro-check` builds each of the 20 pilot packages
  twice, with ccache disabled. It compares the files in each package, ignoring
  the signature, and reports the percentage that are bit-identical. This is a
  published indicator, **not** a release gate.

**Later:**

- deterministic GPKG archives (timestamps and file order, to be checked in
  Portage);
- reproducible kernel, initramfs and ISO;
- an independent rebuilder on a second machine;
- build attestations;
- diffoscope integration in the tests.

### ADR-5: Feasibility within 60 GB

**Decision.** The budget in §13 (≈ 43 GB *(est.)*) is checked on a pilot
batch of 20 packages before the scope grows.

If the measured footprint goes over 60 GB, apply the smallest reductions
first:

1. Lower the ccache cap from 5 GB to 2 GB.
2. Delete stage0 once stage3 is validated.
3. Build LLVM with `LLVM_TARGETS="X86"` only.
4. Delete the ISO work directory as soon as the ISO is produced.
5. As a last resort, reduce the reference set from 100 to 50 packages.

---

## 3. System overview

```
 ┌──────────────────────────────────────────────────────────────────────┐
 │ L5  Installer (TUI)   disk → fs → bootloader → user/sudo → install   │
 ├──────────────────────────────────────────────────────────────────────┤
 │ L4  Artifacts         stage3 tarball · signed binhost · live ISO     │
 ├──────────────────────────────────────────────────────────────────────┤
 │ L3  yoi               CLI · policies · flag fallback · cleanup hooks │
 │                       ──────────── calls ────────────▶ emerge/emaint │
 ├──────────────────────────────────────────────────────────────────────┤
 │ L2  Repositories      ::yoicore (main) + overlays · profile · keys   │
 │                       git branch "recipes" (recipes + cache)         │
 ├──────────────────────────────────────────────────────────────────────┤
 │ L1  Build system      Portage · sandbox · ccache · CPU flags · gpkg  │
 ├──────────────────────────────────────────────────────────────────────┤
 │ L0  Bootstrap seed    LFS ch. 5–7 (stage0), built on a host distro   │
 └──────────────────────────────────────────────────────────────────────┘
```

### 3.1 Repository layout (this git repository)

```
yoicore-linux/
├── README.md, LICENSE                 GPL-2.0
├── docs/                              architecture, roadmap, test plan
├── Makefile                           make test | lint | check | selftest
├── bootstrap/                         L0: LFS stage0 scripts, stage0 → stage3
│   └── lfs/<version>/                 LFS book steps, kept verbatim
├── repo/yoicore/                      L2: main ebuild repository (::yoicore)
│   ├── metadata/layout.conf
│   ├── profiles/yoicore/amd64/        the single profile (no parent)
│   ├── sets.conf, sets/               @yoicore-reference, @yoicore-pilot
│   ├── eclass/
│   └── <category>/<package>/
├── config/client/etc/portage/         L1: what an installed system ships
├── config/build/etc/                  L1: build host additions (ccache, signing)
├── pipeline/                          L1/L4: keys, snapshot, build, measure,
│                                      cleanup, repro, ISO
├── tools/                             Gentoo import, closures, repro check
├── yoi2/                              L3: yoi, the package manager in Rust (C50, C76)
├── installer/                         L5: curses TUI installer + tests
├── branding/, site/                   artwork, GRUB theme; download page
├── .github/workflows/                 CI chains: bootstrap, images, binpkgs, install test
├── tests/ci/                          the steps those chains run
└── tests/vm/                          QEMU harness (+ selftest/ fake ISO)
```

---

## 4. Bootstrap (L0 → stage3)

```
 seed host (Debian stable VM, first bootstrap only)
   │  LFS ch. 5   cross toolchain (binutils, gcc, glibc, libstdc++)
   │  LFS ch. 6   cross-compiled temporary tools
   │  LFS ch. 7   chroot, temporary tools (incl. Python, Perl, ...)
   ▼
 stage0 (chroot)
   │  + Portage installed from its source archive, configured for ::yoicore
   │  + FEATURES="-sandbox -usersandbox", until sys-apps/sandbox is merged
   │  emerge --oneshot sys-apps/sandbox, then re-enable sandbox features
   │  emerge @system          (GCC builds; this replaces LFS ch. 8)
   │  emerge llvm-core/{llvm,clang,lld,compiler-rt}
   │  switch default CC/CXX to Clang; record GCC-only exceptions
   │  emerge --emptytree @system (optional; measured in the pilot)
   ▼
 stage3 tarball  ──▶  input to the ISO and the installer
```

Rules:

- **Downloads happen on the host; builds happen in the chroot.** Inside the
  chroot, `emerge --pretend --fetchonly` lists the URLs it needs. The host
  downloads them into a shared `DISTDIR`. Portage then checks them against
  the Manifests as usual. This way stage0 needs neither TLS nor network
  access.
- **Stage0 is disposable.** It is deleted once the stage3 is validated
  (ADR-5).
- **The host must meet the LFS host requirements.** The bootstrap script
  checks them first (the `version-check.sh` equivalent).
- **No foreign package manager in yoiCore's scripts.** The seed host's
  prerequisites are part of its VM image (`tests/vm/create-build-vm.sh`,
  cloud-init). Once a stage3 exists, build hosts are yoiCore systems and get
  their tools with `yoi install` (`tests/vm/e2e-bootstrap.sh`, phase
  `prereq`). Downloads use wget when present, else curl.
- **Clean ROOT.** `@system` is emerged with `--root=/var/tmp/stage3` into an
  empty tree; the LFS-built tools of stage0 are declared in
  `package.provided`, so Portage does not rebuild them in stage0 itself.
- **Current Portage requires bash ≥ 5.3.** The host runs Portage tools
  uninstalled through `pipeline/portage-tool.sh` (`YOI_BASH`).

---

## 5. Toolchain and compiler flags

### 5.1 Compilers

- The profile sets `CC=clang`, `CXX=clang++`, `LD=ld.lld`, `AR=llvm-ar`,
  `NM=llvm-nm` and `RANLIB=llvm-ranlib`.
- Some packages are built with GCC. They are listed in the profile's
  `package.bashrc`, pointing to `bashrc/gcc.bashrc`: `sys-libs/glibc`,
  `sys-devel/gcc` itself, binutils, and those Clang refuses (C56).

### 5.2, 5.3 (removed)

The processor flags of a user's machine and the fallback ladder went away with
`--source` (C101).

### 5.4 Published binpkgs

Published binpkgs are built with `-march=x86-64-v2 -O2 -pipe`, with no
fallback applied silently. A package that needs a fallback is flagged in the
build report.

---

## 6. Repositories (L2)

### 6.1 Main repository `::yoicore`

- `metadata/layout.conf`:
  - `masters =` (empty): the repository is self-contained;
  - `manifest-hashes = BLAKE2B SHA512`;
  - `thin-manifests = true`;
  - `sign-manifests = false` (the tree is signed as a whole by its git
    commit, §6.5).
- The repository has its own copies of the needed eclasses, plus
  `profiles/use.desc`, `use.local.desc` (generated), `license_groups`,
  `categories` and the `arch.list` file for amd64.
- **One ebuild per package** (one version). `SLOT` and `SUBSLOT` are kept
  exactly as imported. `KEYWORDS="amd64"` everywhere.
- **Global USE flags are identical to Gentoo's**: `profiles/use.desc` is
  copied as is.

### 6.2 Importing from Gentoo

`tools/import_gentoo.py cat/pkg` does the following:

1. Copies the latest suitable ebuild, its `files/`, its `metadata.xml` and
   the eclasses it needs.
2. Records the origin (Gentoo commit hash, date) in `repo/yoicore/IMPORTS`.
3. Regenerates the Manifest.

Rules for imported ebuilds:

- Copyright headers **MUST be kept**; GPL-2 requires it.
- Gentoo branding MUST NOT ship to users. `os-release` and the default
  `/etc/issue` come from our `sys-apps/baselayout` (§11).
- After import, maintenance is independent; nothing is sent upstream.

### 6.3 Profile

There is a single profile: `profiles/yoicore/amd64`. It is **flat: no
`parent` file**, no Gentoo profile underneath (yoiCore is built from LFS,
not derived from Gentoo). It is written from scratch and sets:

- EAPI 8, `ARCH=amd64`, `LIBDIR_amd64="lib"` (LFS layout), full
  `USE_EXPAND` / `USE_EXPAND_VALUES_*` lists so imported ebuilds resolve;
- one Python target; `USE` defaults for a desktop, console packages opt out (C41);
- the compiler environment (§5): Clang by default, GCC exceptions in
  `package.bashrc`;
- `FETCHCOMMAND` / `RESUMECOMMAND` with **curl** (wget is not packaged);
- `packages`: the `@system` set (79 named atoms), trimmed as recorded
  in C21–C22; `package.use`: optional runtime dependencies turned off.

Branding: `eclass/branding.eclass` is yoiCore's own version (never
overwritten by imports); `os-release` has `ID=yoicore` and **no `ID_LIKE`**.

Sets: every file of `sets/` is a set `@<file name>` (`sets.conf`), among
them `@yoicore-reference` (the MVP reference set, roadmap §4),
`@yoicore-pilot` (the 20 pilot packages, roadmap §3) and `@yoicore-desktop`
(C37). The full list is in roadmap §4.2.

### 6.4 Hybrid update policy (described only; not tooled in the MVP)

- **Base** packages (`@system` plus the toolchain) are bumped in scheduled
  windows: one per quarter after the MVP.
- **Desktop** packages are bumped continuously.

The mechanism later will be a list in `sets/base` plus CI checks. In the
MVP, every package follows the "base" rules.

### 6.5 Hosting and sync

Installed systems sync with git from the branch `recipes` of the development
repository (C66). Its root is the content of `repo/yoicore` plus
`metadata/md5-cache`, and it always holds one commit:

```
 push to main touching repo/yoicore
      │ .github/workflows/recipes.yml
      ▼
 pipeline/publish-recipes.sh: git archive → egencache (reuses the previous
      │                       cache) → one commit (signed with S-repo if set)
      ▼ force-push, built-in token
 branch "recipes" ──▶ clients: emaint sync (git fetch --depth 1)
```

On the client (`config/client/etc/portage/repos.conf/yoicore.conf`):

```
sync-type = git
sync-uri = https://github.com/knsumed/yoicore-linux.git
sync-git-clone-extra-opts = --branch recipes
sync-git-verify-commit-signature = true     # false on unsigned builds (C54)
sync-openpgp-key-path = /usr/share/openpgp-keys/yoicore.asc
sync-openpgp-key-refresh = no     # our key is on no keyserver (WKD later)
```

Portage clones only into an empty directory, and the ISO needs its tree before
the first sync (the profile is in it). Until C101, `pipeline/seed-recipes.sh`
therefore made that tree a checkout with an empty commit when the ISO is built; the
first sync replaces the files. The checkout belongs to Portage: a sync
discards local changes in it, as rsync did. Own recipes go into an overlay.

Portage's defaults also know Gentoo's repository and would fetch it at each
`emaint sync --auto`; our `repos.conf` turns that off.

`make.conf` is a directory on clients and build hosts
(`make.conf/00-yoicore.conf`, …), so pipeline and installer add files
instead of editing one. `pipeline/snapshot.sh` makes the same tree for an rsync
server (gemato-signed MetaManifest); nothing uses it today.

Overlays use the same format. Each has its own `repos.conf` entry and may
be signed with its own key.

---

## 7. Build pipeline (L1)

```
 ebuild (::yoicore@commit)
    │ yoi / pipeline/build  (emerge --buildpkg, in a sandbox)
    ▼
 PORTAGE_TMPDIR/cat/pkg  ─▶ compile (ccache) ─▶ image ─▶ merge
    │                                              │
    │ on success: WORKDIR removed                  └▶ gpkg written to PKGDIR
    │ on failure: fail-clean (log kept)                 signed (binpkg-signing)
    ▼
 post-hook: eclean-dist (when needed) · ccache -c · fstrim · measurement line
```

`make.conf` (build host):

```
FEATURES="sandbox usersandbox userpriv network-sandbox ipc-sandbox
          pid-sandbox ccache buildpkg binpkg-signing gpg-keepalive
          clean-logs fail-clean split-log"
BINPKG_FORMAT="gpkg"
BINPKG_COMPRESS="zstd"
BINPKG_GPG_SIGNING_KEY="<binpkg subkey fingerprint>"
CCACHE_DIR="/var/cache/ccache"            # max_size in ccache.conf (5G)
PORT_LOGDIR="/var/log/portage"
PORT_LOGDIR_CLEAN='find "${PORT_LOGDIR}" -type f ! -name "summary.log*" -mtime +7 -delete'
PORTAGE_TMPDIR="/var/tmp"                 # on disk, not tmpfs (RAM-bound VM)
```

### 7.1 Cleanup policy

These cleanup rules are mandatory.

| What | When | How |
|---|---|---|
| Build directory | after each package | Portage default (no `keepwork`) + `fail-clean` |
| Logs | continuously | `clean-logs` + `PORT_LOGDIR_CLEAN` |
| Source archives | after each batch, or when free space < 10 GB | `eclean-dist --deep` |
| ccache | continuous cap | `max_size = 5G` (ADR-5 may lower it to 2G) |
| Old binpkgs | after each batch | `eclean-pkg --deep` |
| Thin disk | after each cleanup | `fstrim -av` (needs `discard=unmap`) |

### 7.2 Measurement

`pipeline/measure` runs alongside every build. Every 10 s it writes `df`
values (used and free) and the package currently building, into
`measure/<run>.csv`. At the end of the run it records:

- per-package wall time;
- peak space used;
- final installed size (`qsize`);
- binpkg size.

The roadmap's pilot table is generated from these files.

---

## 8. Binary packages

- **Format:** GPKG, a tar containing `metadata.tar.zst`, `image.tar.zst` and
  `Manifest`, each with a detached signature.
- **Binhost layout:** flat file names spread over the GitHub releases
  `packages`, `packages-2` … (C54), each with its own `Packages` index.
- **Client `binrepos.conf`:** one entry per release,

  ```
  [yoicore]
  sync-uri = https://github.com/knsumed/yoicore-linux/releases/download/packages
  priority = 10
  verify-signature = true
  ```

- **Default policy:**
  - `FEATURES="getbinpkg binpkg-request-signature"`;
  - `EMERGE_DEFAULT_OPTS="--binpkg-respect-use=y"`, so a USE mismatch falls
    back to a local source build when `emerge` is called directly; `yoi`
    adds `--usepkgonly` and compiles only with `--source` (C70);
  - a package without a valid signature is rejected, except on systems
    installed from an unsigned ISO, which is every ISO before `iso-20261225` (C54).
- **Local cache:** packages built locally go into the local `PKGDIR`, so
  test VMs reuse them (`--usepkg`). A rebuild from the cache MUST NOT
  recompile anything whose ebuild, USE flags and CFLAGS are unchanged.

---

## 9. Signing and trust chain

```
 yoiCore master key (certify-only, OFFLINE, backed up on paper + USB)
   ├── subkey S-repo   signs the commit of the branch "recipes" (::yoicore)
   ├── subkey S-pkg    signs binpkgs (gpkg)
   └── subkey S-iso    signs SHA256SUMS of ISO and stage3 releases
```

| Artifact | Signed by | Verified by | When |
|---|---|---|---|
| Recipes (branch `recipes`) | S-repo, on the git commit | `emaint sync` (`sync-git-verify-commit-signature`) | every `yoi update` |
| Source archives | — (hashes in signed Manifests) | Portage, on fetch | every build |
| Binpkg | S-pkg (`binpkg-signing`) | Portage (`binpkg-request-signature`) | every binary install |
| Package lists of the binhost | S-pkg (`Packages.asc`, C75) | yoi 2 (Portage does not look at it) | every `yoi refresh` and `yoi update` |
| ISO / stage3 | S-iso (`SHA256SUMS.asc`) | user, plus the installer for stage3 | download / install |

- **The public key is distributed** by `sec-keys/openpgp-keys-yoicore`,
  which is part of `@system` and is therefore present in the stage3 and on
  the ISO.
- **Only subkeys live on the build machine**, never the master key.
- **Binpkg verification keyring:** `/etc/portage/gnupg` (`/etc/yoi/gnupg` on an installed system, C140)
  (`BINPKG_GPG_VERIFY_GPG_HOME`), created by
  `pipeline/keys/init-verify-keyring.sh` (C34). Portage checks every binpkg
  it signs right away against this keyring. `pipeline/gpkg_verify.py`
  checks a whole `PKGDIR` independently of Portage (Manifest signature,
  member sizes and hashes, detached signatures of `metadata` and `image`).
- **Rotation:** subkeys expire after one year. Before expiry, the keyring
  package is updated with new subkeys and the old ones are revoked.
- **Out of scope for the MVP:** freeze protection (ADR-2), rollback protection
  in Portage (yoi 2 has it for the package lists, C75) and hardware tokens.

---

## 10. The engine of the install scripts

`yoi` is the only package manager of an installed system (C101). Packages
bring scripts to run before and after they are copied (EAPI 8). `yoi` runs
them with Portage's `ebuild`, which is not a command of the system:

| Where | What |
|---|---|
| `/usr/lib/yoi` | the commands of Portage (`app-admin/yoi-engine`); not in `PATH` |
| `/usr/share/yoicore/engine` | its settings (`PORTAGE_CONFIGROOT`), from `app-misc/yoicore-sets` |
| `/usr/share/yoicore/repo` | sets and profile, from the same package; no recipes |
| `/etc/yoi` | the package servers (`binrepos.conf`), the installer's keyring, the user's `sets`, `hold`, `make.conf` (C140) |

The build machines use the same package with `/usr/lib/yoi` in `PATH`
(`bootstrap/lib.sh`), and the recipes.

---

## 11. Distribution artifacts (L4)

| Artifact | Built by | Content |
|---|---|---|
| `stage3-yoicore-<date>.tar.zst` | `bootstrap/stage0-to-stage3.sh` | `@system` + LLVM toolchain + `yoi` + keyring |
| Kernel | `sys-kernel/vanilla-kernel` (dist-kernel eclass) | upstream kernel, distribution config, built as a binpkg |
| Initramfs | `dracut` (`dmsquash-live` module for the ISO) | |
| `yoicore-<date>-x86_64.iso` | `pipeline/make-iso.sh` | GRUB (BIOS + UEFI) via `grub-mkrescue`/xorriso, volume `YOICORE`, menu on screen and on ttyS0; dracut `dmsquash-live` + `yoicore-live` initramfs; `yoicore/yoicore-rootfs.squashfs` (zstd: stage3 + kernel + firmware + dracut + openssh + installer, from binpkgs only), booted live and unpacked by the installer (C54), and its `SHA256SUMS`, signed once the keys exist |

**Branding:**

- `sys-apps/baselayout` is built with yoiCore values from
  `branding.eclass`: `os-release` (`ID=yoicore`, no `ID_LIKE`), `/etc/issue`.
- `branding/yoicore.svg`, an Eye of Ra drawn for yoiCore, is the logo (C105):
  boot menu, fastfetch (patch in `app-misc/fastfetch`), live ISO, site, and the
  icon `yoicore` that `os-release` names (`LOGO`). `branding/yoi-logo.png` is the
  maintainer's file, never edited. Artwork: CC BY-SA 4.0 (C31).

---

## 12. Installer (L5)

```
 boot live ISO ─▶ yoi-installer (curses hub) ── or ──  --answers file.toml
        │
  1. keymap / locale / timezone
  2. disk       ── list block devices (lsblk --json), confirm wipe;
                   or only its free space, beside Windows (C108)
  3. layout     ── GPT: [1 MiB bios_grub][512 MiB ESP vfat][root]
  4. filesystem ── btrfs (default; earlier versions, C99) | ext4
  5. bootloader ── GRUB (default): UEFI if /sys/firmware/efi, else BIOS
  6. hostname
  7. user       ── name, password, member of wheel; sudo enabled for wheel
  8. root pw    ── optional (locked by default, sudo is the elevation path)
  9. desktop    ── KDE Plasma, from the binhost (default when online) | 45 others | none
 10. summary    ── explicit confirmation, nothing is written before this
        │
  install: verify the system image → partition → mkfs → mount → unpack it
           → fstab by UUID → locale, users/sudoers → rc-update (sshd off;
           dhcpcd, or NetworkManager with a desktop)
           → desktop → grub-install → grub-mkconfig → unmount
           → reboot prompt
```

- **Interface:** one hub screen (Python stdlib `curses`, no `dialog`): a
  grouped menu on the left (network, keyboard, language, timezone, disk,
  filesystem, bootloader, hostname, root password, user, SSH server,
  desktop, install, abort), an Info panel on the right, a key bar at the bottom.
  Required entries are marked `*`. Gray theme (256-color grays; black on
  light gray on the 8-color Linux console); yellow only for warnings. The
  hub is a state machine that produces draw operations, so it is unit
  tested without a terminal (`hub.py`); `screen.py` only paints.
- **Unattended mode for tests:** QEMU passes an answers file through fw_cfg
  (`opt/yoicore/answers`); the live system runs the installer with
  `--yes`, prints `YOICORE-INSTALL: OK|FAILED` on ttyS0 and powers off.
  Answers may add kernel parameters and SSH keys (`sshd` is then enabled).
- **Structure:** the interactive front-end and the answers file both
  produce the same `InstallPlan` object. An executor applies it. The plan
  can be unit-tested without touching any disk.
- **Offline:** the base system comes from the ISO and does not need the
  network. The desktop does (C54): offline, only the text console is offered.
  Without a cable, the network entry connects to Wi-Fi (`iwctl`, C69), and the installed
  system keeps that network.
- **Error handling:** each step is logged to `/var/log/yoi-installer.log`.
  On failure, the installer unmounts everything and shows the log. No
  automatic rollback.
- **Manual partitioning (C156):** `cfdisk` inside the installer, then a use for each partition.
- **Not included:** resizing the partitions of another system, RAID/LVM,
  atomic updates.

---

## 13. Test VMs and resource budget

### 13.1 VMs

| VM | Disk | Role |
|---|---|---|
| `build` | **60 GB qcow2, thin**, `discard=unmap`; 4 vCPU, 8 GB RAM *(assumed)* | bootstrap, builds, binhost, ISO. Created by `tests/vm/create-build-vm.sh` (Debian 13 cloud image as seed host), started by `run-build-vm.sh`, driven by `e2e-bootstrap.sh` over SSH |
| `install` | 20 GB qcow2, thin, one per run, deleted afterwards | `boot-iso.sh`, `e2e-install.sh` ({ext4, btrfs} × {BIOS, UEFI}), `e2e-packages.sh` |

Without KVM the harness falls back to TCG and multiplies its timeouts
(`VM_TCG_FACTOR`, default 6). `tests/vm/selftest/make-fake-iso.sh` builds a
stand-in ISO with the same contract as the real one, to test the harness
itself (`make selftest`).

**Measured for each run:** `df` inside the guest, `qemu-img info` (actual
disk size) on the host, and peak space from `pipeline/measure`.

### 13.2 Disk budget (`build` VM) *(est.)*

| Item | GB |
|---|---|
| Host OS (Debian minimal + LFS host tools) | 4 |
| LFS sources + stage0 (deleted after stage3) | 4 |
| Final rootfs (`@system` + LLVM) | 4 |
| Source archives (~100 packages) | 3 |
| Peak build (LLVM/Clang, Release, no debug) | 8 |
| ccache (cap) | 5 |
| Binpkgs (zstd) | 2 |
| Ebuild repository + Forgejo + rsync snapshot | 2 |
| ISO work directory | 6 |
| Swap file | 4 |
| Logs and miscellaneous | 1 |
| **Total** | **≈ 43** (≈ 28 % margin) |

### 13.3 Build times, 4 vCPU *(est.)*

| Step | 4 vCPU | 2 vCPU |
|---|---|---|
| LFS stage0 (ch. 5–7) | 1–2 h | 2–4 h |
| `@system` through Portage, no tests | 4–8 h | 8–15 h |
| LLVM + Clang + lld + compiler-rt | 3–6 h | 6–12 h |
| Kernel (dist config) | 1–2 h | 2–4 h |
| ISO | < 0.5 h | < 1 h |
| Full rebuild from the local binpkg cache | < 1 h | < 1.5 h |

---

## 14. Test strategy

The full test plan is in [`test-plan.md`](test-plan.md). The three
mandatory end-to-end tests are:

1. **Bootstrap test:** the LFS bootstrap runs to stage3 inside the 60 GB
   QEMU VM, and the footprint is measured.
2. **Installation test:** the ISO boots in the `install` VM, an answers
   file drives the installer, and the installed system reboots to a login
   prompt.
3. **Package test:** the reference set is installed and removed through
   `yoi`, from source and from binpkg, in the installed system.

---

## 15. Security considerations

| Topic | MVP position |
|---|---|
| Sandbox | Portage `sandbox`, `usersandbox`, `network-sandbox`, `ipc-sandbox` and `pid-sandbox` are on. Builds run as the `portage` user. |
| Signature verification | Designed as mandatory for both recipes and binpkgs; a failed sync aborts with exit code 5. **Off until the maintainer's keys exist** (C54): the ISO and the binpkgs are protected by HTTPS and SHA-256 only, the recipes by HTTPS only (C66). |
| Key material | The master key is offline; only subkeys are on the build host. |
| `sudo` | `wheel` only. No `NOPASSWD`. `root` is locked by default. |
| Network services | None enabled by default. `sshd` is installed but not started. |
| Known gaps | Rollback/freeze attacks (ADR-2), no secure boot, no hardened profile. |

---

## 16. Uncovered choices

These are the simplest options compatible with the decisions already taken.
They can be revisited.

| # | Topic | Choice |
|---|---|---|
| C1 | Host distro for the bootstrap | Debian stable (meets the LFS host requirements; free) |
| C2 | Language of `yoi` and the installer | Python, the same runtime as Portage |
| C3 | TUI toolkit | Python stdlib `curses` (was `dialog`; changed for the hub layout, no extra dependency) |
| C4 | Profile structure | Flat profile `yoicore/amd64`, no parent (LFS-based); `LIBDIR_amd64=lib` |
| C5 | Baseline for published binpkgs | x86-64-v2 |
| C6 | CPU flag detection | psABI level from `ld.so --help`, plus `cpuid2cpuflags`; no `-march=native` |
| C7 | GCC kept alongside Clang | For glibc, for bootstrapping and as fallback (T1) |
| C8 | Kernel | `sys-kernel/vanilla-kernel` (dist-kernel, no distro patches) |
| C9 | Initramfs | dracut |
| C10 | ISO tooling | `grub-mkrescue` (xorriso) + squashfs; no catalyst |
| C11 | Main repository name | `yoicore` (`repo/yoicore/`), not `*-overlay`, because it is the master repository |
| C12 | Python targets | a single target |
| C13 | Binhost server | any static HTTP server (e.g. darkhttpd); LAN-only in the MVP. Superseded by C54 |
| C14 | Install source | stage3 tarball on the ISO (offline install). Since C54, the live system's own squashfs |
| C15 | Partitioning | GPT with both `bios_grub` and ESP, so one layout boots BIOS and UEFI |
| C16 | Btrfs layout | replaced by C99 |
| C17 | Install-test VM | separate VM with a 20 GB thin disk; not counted in the 60 GB |
| C18 | Release versioning | date-based (`YYYY.MM.DD`) |
| C19 | Test framework | pytest for Python; bash + QEMU serial console for VM tests |
| C20 | Code hosting during the prototype | GitHub repository `knsumed/yoicore-linux` for code (private at first, public since 2026-12-20, C54). Forgejo (self-hosted) is the target host for ebuild repositories (§6.5). |
| C21 | `@system` content | LFS chapter 8 packages used only to build others (expect, gperf, intltool, XML-Parser, Python build backends, jinja2) and vim are left out; Portage pulls them at build time when needed |
| C22 | Optional runtime dependencies | turned off in `package.use` when a console base does not need them (debuginfod, device-mapper in grub, iptables in iproute2, ssl in gnupg, qmanifest, passwdqc, sendmail, netifrc, man in btrfs-progs) |
| C23 | Package counting for the 50–100 target | named reference packages are counted (virtuals, acct-*, perl-core, app-alternatives, sec-keys excluded); the full closure is reported separately against the 54 GB gate |
| C24 | Download tool | curl (Portage `FETCHCOMMAND`, bootstrap downloads); wget is not packaged; curl without HTTP/3 and c-ares |
| C25 | make.conf | a directory (`make.conf/NN-*.conf`) on every system |
| C26 | Key distribution | `sec-keys/openpgp-keys-yoicore`; clients do not refresh keys from keyservers (`sync-openpgp-key-refresh = no`) |
| C27 | Kernel version | `vanilla-kernel` LTS branch (6.18 at import), even though it is `~amd64` upstream |
| C28 | Unattended install channel | QEMU fw_cfg (no second ISO, no 9p) |
| C29 | Installer colors | gray theme (maintainer request), yellow only for warnings |
| C30 | Build host prerequisites | seed host: declared in the VM image; yoiCore build hosts: `yoi install`; no foreign package manager called by yoiCore scripts |
| C31 | License of the branding artwork | © the maintainer (author of `yoi-logo.png` and of the terminal-logo source picture), **CC BY-SA 4.0**; revisable by the maintainer at any time before a public release |
| C32 | J2.3 counting rule | pkgcheck errors are blocking except `NonsolvableDepsInStable` and `PkgMetadataXmlInvalidPkgRef`, which come from `::yoicore` being a curated subset (USE-conditional deps and metadata refs to packages not imported); their counts are recorded at each run (`make pkgcheck`) |
| C33 | License texts and imported eclasses | `tools/import_gentoo.py` copies the license texts each imported ebuild or eclass names (`--sync-licenses` for the whole tree) and rewrites eclass `KEYWORDS` defaults to `amd64` |
| C34 | Binpkg verify keyring | one keyring layout for build host and clients: `/etc/portage/gnupg`, public key only, ownertrust on the master key, trustdb checked, world-readable (Portage verifies as `nobody`); created by `pipeline/keys/init-verify-keyring.sh` |
| C35 | Source archive of yoiCore's own packages | `make dist`: `git archive` of `LICENSE README.md yoi installer` with fixed mtime and `gzip -n` (same sources → same bytes); `make manifest` writes the `DIST` lines |
| C36 | Build machine while no KVM host is available | GitHub-hosted runners of the private repository (`.github/workflows/bootstrap.yml`): KVM, 2 vCPU, 7 GB RAM, about 45 GB disk after cleanup, jobs of at most 6 h, 2000 free minutes a month. The bootstrap runs as a chain of resumable steps with checkpoints in the Actions cache (`tests/ci/bootstrap-step.sh`). Ubuntu 24.04 runner as seed host (26.04 ships Rust coreutils, rejected by the LFS host check). Test infrastructure only: nothing is published, and the maintainer's own KVM host replaces it when available |
| C37 | Desktop environment | advina, the maintainer's own desktop, is the default since 2026-12-19 (maintainer's decision, C49): `@yoicore-desktop` = `@yoicore-advina` + firefox-bin. Before: COSMIC (maintainer's choice; Cinnamon, then Xfce as fallbacks), still in the repository, imported from the third-party `cosmic-overlay` with `tools/import_gentoo.py --master`; live-only dependencies (`pop-theme-meta-9999`) dropped; set `@yoicore-desktop` |
| C38 | Default language and keyboard | English (`en_US.UTF-8`), US QWERTY, UTC; changed in the installer hub |
| C39 | Web browser | `www-client/firefox-bin` (Mozilla's official binary, MPL) instead of a 8-12 h source build |
| C40 | LLVM version | one LLVM for the whole system, slot 22 (`LLVM_SLOT="22"`, newer slots in `use.mask`): Mesa supports LLVM up to 22, COSMIC 22-23; two LLVMs would cost 4-5 h of build each |
| C41 | Desktop USE flags | global in the single profile (`X wayland elogind dbus udev alsa pipewire opengl vulkan gtk …`), like Gentoo's desktop profile; console-only packages of `@system` opt out in `package.use` when a flag would pull GUI libraries |
| C42 | Go and Lua exceptions | Go is built from source, bootstrapped by Gentoo's prebuilt `dev-lang/go-bootstrap` (BSD, like `rust-bin` for Rust); neovim and its Lua modules use LuaJIT per package (`package.use`), the system Lua stays 5.4 |
| C43 | Package sets | thematic sets in `repo/yoicore/sets/` (`desktop`, `wl`, `gtkapps`, `qtapps`, `reference`, `cli`, `cli-extra`, `cli3`, `apps`, `office`, `media`, `av`, `gfx`, `net`, `inet`, `sec`, `dev`, `devtools`, `lang`, `lang2`, `python`, `admin`, `server`, `db`, `virt`, `vm`, `hw`, `boot`, `mobile`, `print`, `studio`, `cad`, `games`, `emu`, `backup`, `comm`, `edu`, `docs`, `tex`, `i18n`, `sci`, `fonts`, `fonts-extra`, `devops`, `wm`, `gnomeapps`, `kdeapps`, `science`, `audio`, `security`, `games-extra`, `writing`, `sysmon`, `net-extra`, `astro`, `math`, `retro`, `files`, `shell`, `music`, `video-extra`, `bio`, `chem`, `lang3`, `dev-libs`, `container`, `mail`, `crypto`, `data`, `web-dev`, `fun`, `fonts-intl`, `x11-utils`, `gtk-extra`, `docs-extra`, `pentest`, `netsrv`, `backup-extra`, `games3`, `fonts-code`, `pylibs`, `maps`, `sdr`, `perl-libs`, `laptop`, `codecs`, `net-clients`, `spell`, `lua-tcl`, `text`, `pylibs2`, `aspell`, `pylibs3`, `clibs`, `tree-sitter`, `x11-misc`, `sysadmin`, `perl-libs2`, `clibs2`, `perl-libs3`, `pylibs4`, `netlibs`, `medialibs`, `perl-libs4`, `pylibs5`, `medialibs2`, `devutils`, `rustgo`, `pytest`, `pytestlibs`, `doctools`, `sound-extra`, `graphics-extra`, `sys-extra`, `app-extra`, `sound-extra2`, `graphics-extra2`, `sys-extra2`, `app-extra2`, `sound-extra3`, `x11-extra`, `sys-extra3`, `app-extra3`, `perl-extra`, `python-extra`, `sound-extra4`, `x11-extra2`, `sys-extra4`, `app-extra4`, `perl-extra2`, `python-extra2`, `x11-extra3`, `sys-extra5`, `app-extra5`, `perl-extra3`, `python-extra3`, `net-extra2`, `x11-extra4`, `sys-extra6`, `app-extra6`, `perl-extra4`, `python-extra4`, `net-extra3`, `vim-extra`, `vim-extra2`, `perl-extra5`, `python-extra5`, `x11-extra5`, `app-extra7`, `emacs-extra`, `emacs-extra2`, `vim-extra3`, `perl-extra6`, `python-extra6`, `x11-extra6`, `emacs-extra3`, `emacs-extra4`, `emacs-extra5`, `perl-extra7`, `python-extra7`, `libs-extra`, `net-extra4`, `net-extra5`, `sys-extra7`, `media-extra`, `dev-extra`, `fonts-extra2`, `emacs-extra6`, `perl-extra8`, `python-extra8`, `libs-extra2`, `x11-extra7`, `app-extra8`, `emacs-extra7`, `perl-extra9`, `python-extra9`, `libs-extra3`, `x11-extra8`, `app-extra9`, `gui-extra`, `kde-extra`, `dev-extra2`, `sci-extra`, `net-extra6`, `media-extra2`, `emacs-extra8`, `fonts-extra3`, `x11-extra9`, `libs-extra4`, `python-extra10`, `app-extra10`, `net-extra7`, `kde-extra2`, `sci-extra2`, `media-extra3`, `sys-extra8`, `gui-extra2`, `emacs-extra9`, `perl-extra10`, `python-extra11`, `libs-extra5`, `app-extra11`, `x11-extra10`, `net-extra8`, `net-extra9`, `media-extra4`, `sys-extra9`, `sci-extra3`, `dev-extra3`, `popular`, `kde`, `desktops`, `wayland-tiling`, `more`, `more-dev`, `more-system`, `more-apps`); USE changes for a set go in its own `# --- <theme> set ---` block of `package.use` |
| C44 | Build cycles of the first `@system` build | broken the way Gentoo's stage builds do: `sys-libs/pam -elogind` only while `@system` is built from stage0 (`bootstrap/portage/package.use.bootstrap`, removed from the stage3, whose `--emptytree` rebuild restores it); libxcrypt and shadow added to stage0 (LFS ch. 8 steps 39-40) so `acct-*` packages find `groupadd`/`useradd` on the build host. Found by resolving `@system` with `package.provided` and no `--emptytree` |
| C45 | Testing (`~amd64`) imports | stable versions by default; a version that is only `~amd64` upstream is imported (`--allow-testing` or `--version`) only when no stable version exists and the package is needed (kernel C27, COSMIC C37, tree-sitter for neovim, the QEMU/libvirt VM stack, at the maintainer's "do what is best", 2026-12-18). Such lines carry a 4th column `testing` in `repo/yoicore/IMPORTS`, written by `import_gentoo.py`, because the ebuild's KEYWORDS is rewritten to `amd64`; `grep -c testing$ IMPORTS` lists them. Extended 2026-12-21 (simplest option compatible with one version per package): a testing version is also taken when the stable one cannot work with the versions already in the repository (Elixir 1.20 for Erlang 29, libpqxx 7.10 for Python 3.14); the reverse case pins an older stable version (BCFtools 1.23.1 for htslib 1.23, doctest 2.4 for Rspamd) |
| C46 | harfbuzz with ICU in the base system | `media-libs/harfbuzz icu` in the profile's `package.use`, so that TeX Live (texlive-core, XeTeX) can be built: it adds `dev-libs/icu` to `@system` (321 → 322 packages, about 10 minutes of build). Maintainer's decision, 2026-12-19, after `@yoicore-tex` was first dropped for it |
| C47 | pillow image formats in the base system | `dev-python/pillow webp tiff lcms` in the profile, with `media-libs/libwebp -opengl` and `media-libs/tiff -opengl` so that no X11 or OpenGL library follows: `@system` grows by libwebp, tiff and lcms (322 → 325). It unblocks inkscape, matplotlib, pdfarranger and freecad. Maintainer's decision, 2026-12-19 |
| C48 | Two configuration roots for the stage3 build | Stage0's `/etc/portage` describes stage0's "/" only (LFS tools in `package.provided`, plus meson, Portage and the six `app-alternatives` whose LFS program already exists); the stage3 ROOT gets its own copy without `package.provided` (`emerge --config-root=/var/tmp/stage3 --root=/var/tmp/stage3`). With one configuration, Portage left glibc, bash and coreutils out of the stage3. `dev-lang/python` is no longer provided: LFS has 3.13, the profile targets 3.14, `package.provided` ignores slots and `has_version` ignores `package.provided`; Python 3.14 is built into "/" with `USE=build` (and util-linux with `USE=build`), and the "llvm" phase rebuilds both with the profile's USE. Portage's scripts are pinned to the Python they were installed for. Found by a local dry run of the "sandbox" and "system" phases with Portage 3.0.84 before the CI reached them. Simplest option compatible with C36 |
| C49 | advina packaged as an optional desktop | `gui-wm/advina` builds the maintainer's own desktop exactly as published (snapshot of commit da10573, MIT), with no patch; advina is the default desktop since the maintainer's decision of 2026-12-19 (`@yoicore-desktop` includes `@yoicore-advina`; C37). The distfile is the snapshot made by `git archive` + `gzip -n` because this build machine cannot download GitHub's archive; the Manifest must be checked against GitHub's own tarball at the first fetch. The Makefile's optional font download is skipped (no network in the sandbox): the font comes from `media-fonts/outfit` (found through fontconfig). brightnessctl, cliphist and the Outfit font are not in Gentoo and have yoiCore's own ebuilds; their distfiles, like advina's, are `git archive` snapshots whose Manifest lines must be checked against GitHub's tarballs at the first fetch. Simplest option compatible with the maintainer's request (2026-12-19) |
| C50 | yoi 2: binary package manager in Rust | Maintainer's decision (2026-12-19), scheduled right after the MVP: user machines never compile. The build machine keeps Portage and the ebuilds and publishes signed GPKG binpkgs and their index; `yoi` 2 is a Rust client in the style of pacman: download the index, resolve dependencies (simple, one version per package), verify signatures (Sequoia, no external gpg), detect file conflicts, unpack, record installed packages in `/var/db/pkg` so Portage stays usable. Install scripts (`pkg_*` phases) are run by Portage's own `ebuild` command on the vdb entry yoi writes (the binpkg carries the ebuild and its saved build environment), so no second script format is needed. Consequences: USE flags are fixed by the binhost, as on Arch (this replaces "local builds" and per-user USE flags for clients); the binhost must hold every package of the sets. Commands are plain words (maintainer's choice, 2026-12-19): `yoi install`, `remove`, `update`, `search`, no pacman-style flags. Final goal (maintainer, 2026-12-19): a system used like Arch, with a package manager faster than pacman, measured on the same machine against pacman for: index refresh, install of one package with its dependencies, full update, search; the comparison and its numbers go into the roadmap when yoi 2 exists (parallel downloads, parallel signature checks and decompression, a compact binary index). Repository goal: a large binary repository like Arch's official one (15,808 packages, 2026-12-19; yoiCore has 2899 packages), grown set by set after the MVP; every package in it must have a signed binpkg, so the build capacity of the binhost (free CI runners, C36) is the limit to measure. Replaces the Python `yoi` v0.1. Started 2026-12-20 in `yoi2/` (binary `yoi`). Choices made there: no command-line or serialisation crates (hand-written argument parsing and binary index cache `YOI2IX03`, for start-up time); binhost read from `binrepos.conf` (first repository) or `YOI_BINHOST`; collisions as Portage's default `protect-owned` (a file of another package stops the install, an unowned file is replaced with a note); `CONFIG_PROTECT=/etc` minus `/etc/env.d` as in the profile, changed files get a `._cfg0000_` copy; signatures checked with Sequoia (pure Rust crypto, no gpg): the gpkg `Manifest` is clear-signed and gives size and SHA512 of every member, so yoi checks the Manifest signature against `/usr/share/openpgp-keys/yoicore.asc` (from `sec-keys/openpgp-keys-yoicore`) and every member against it, and skips the per-member `.sig` files, which add nothing to that; all packages of a transaction are checked before the first is installed; `--unverified` skips the check (index checksums only); the check is on unless `verify-signature` is `false` or `no`, also with `YOI_BINHOST`; a key must have been valid when it signed, so packages outlive their yearly subkey (Portage refuses them from its expiry on), a revoked key counts for nothing, or only until its revocation if that says retired or replaced; any signing subkey of the maintainer's key is accepted, as in Portage; the package list has its own signature (C75); install scripts (2026-12-20): `pkg_postinst` after the vdb entry is written, `pkg_prerm` and `pkg_postrm` of the removed or replaced version around its unmerge (upgrade order as Portage: new preinst, merge, old prerm, old postrm, new postinst), each through `ebuild <vdb>/<PF>.ebuild <phase>` with `ROOT` set to `--root`; the command comes from `YOI_EBUILD` or `PATH`, `--no-scripts` turns them off; a failing or impossible script is reported, never fatal (the files are already in place), except `pkg_preinst`: a package refuses to be installed there; `pkg_preinst` (2026-12-21) runs on the unpacked image before the merge: the vdb entry is written first (Portage runs an ebuild only from a repository or the vdb; removed again if the merge fails) and `PORTAGE_TMPDIR` points at a build dir whose `image` is yoi's unpacked image, so `${D}` is the image (needed: `x11-misc/xkeyboard-config` renames `xkb.workaround` there, `acct-group`/`acct-user` create the group or user there); blockers honour USE dependencies (`!media-libs/mesa[-libglvnd(+)]`); `yoi install @set` reads the set from `/var/db/repos/yoicore/sets` (sets inside sets too), and a set member installed from the system image but absent from the binhost counts as done; `REPLACING_VERSIONS` is not passed, so scripts act as on a first install; `ldconfig` runs after each transaction. Daily use (2026-12-23): a release of `binrepos.conf` that answers 404 is an empty one (C54 lists releases that are still to come), and the refresh fails only when all of them are missing; lists are asked for with their ETag; what the user asks for is recorded in Portage's own `/var/lib/portage/world` and `world_sets`, so `emerge --depclean` and `yoi unneeded` agree on what must stay; base-system packages (`packages` of the profile) are not removed without `--force`; held packages are in `/etc/yoi/hold`; configuration files follow pacman's rule: the new default replaces a file only when the user did not change it, and gives a `._cfg0000_` copy only when the default itself changed; a file of a package that the same transaction replaces may move to another package; one lock from before the installed packages are read until the end; a name shared by a program and its modules, accounts or plugins means the program (`docker`, not `dev-python/docker`). Review of 2026-12-23: what counts is the system after the change: an installed package must not lose a dependency, so a new library brings the rebuilt packages that use it, or waits with a note (`update`) or an error (`install`); a package that cannot be used is ruled out with its reason and the next attempt does without it; `||` groups are decided last, a satisfied alternative first, then the one without blockers and with the fewest new names; an installed package that a new one blocks is uninstalled when the user did not ask for it and nothing needs it any more; an update is a later version or, for one version, a later `BUILD_TIME`; what the user asked for without a slot moves to the best slot, and only its best version counts as needed; `/etc/portage/sets`, `package.provided` and `CONFIG_PROTECT(_MASK)` of `make.conf` are read; removal looks at linked libraries (`REQUIRES`/`PROVIDES`) too. Files: packages are unpacked in `/var/cache/yoi/stage` (mode 0700), never in `/var/tmp`; everything is checked, and copied when `/usr` is another file system, before the first file moves; a name that `CONTENTS` cannot represent, a device or a FIFO stops the install; a path may become another kind of file, and what the user put there moves to `NAME.backup.0000`; a configuration file the user deleted stays deleted (`--reinstall` brings it back); libraries of a replaced version go at the end of the transaction, except those an installed program still loads; `env-update` runs when `/etc/env.d` changes; scripts run in their own process group, so Ctrl-C lets the package finish. |
| C51 | Desktop on the ISO | Maintainer's choice (2026-12-19): the ISO stays a base system and carries the binpkgs of `@yoicore-reference` and `@yoicore-desktop` (`make-iso.sh` with `YOI_ISO_DESKTOP=1`); the installer's "Desktop" entry (default advina when the medium has binpkgs, else none) emerges `@yoicore-desktop` with `--usepkgonly`, writes `/etc/greetd/config.toml` (advina's login screen, `agreety` as fallback) and enables dbus, seatd (`sys-auth/seatd server`) and greetd (OpenRC service from `gui-libs/greetd-openrc`, ours: Gentoo ships only a systemd unit); the user and greetd join seat, video, input. advina's own `advina-use-greeter` is not used: it calls systemctl. The ISO grows beyond the 1.5 GB of J4.3 (measured when built). The stage3 and the ISO trees now carry a snapshot of the ebuild repository (it was only bind-mounted during the build, which left `make.profile` dangling) |
| C52 | Signing keys and future hosting | Maintainer's choices (2026-12-19): the maintainer creates the key with `docs/signing.md`; the secret subkeys reach CI as Actions secrets and are unlocked in the builder's `/run` (`pipeline/keys/ci-unlock.sh`), never in a checkpoint; without them CI makes unsigned test builds. `sec-keys/openpgp-keys-yoicore` builds `/etc/portage/gnupg` in `pkg_postinst`. Binhost and repository will be hosted on Codeberg (Forgejo, non-profit) once publishing is approved; nothing is published before that |
| C53 | Firmware and GPU drivers | Maintainer's request (2026-12-19): `@yoicore-hardware` (in `@yoicore-desktop`) = linux-firmware, intel-microcode, sof-firmware, wireless-regdb, nvidia-drivers (595, kernel modules built against the vanilla kernel), egl-wayland/egl-gbm, nvidia-vaapi-driver (~amd64, C45), Intel VA-API drivers, vulkan-loader; linux-firmware and intel-microcode are also in `@yoicore-reference` and in every installed system (`make-iso.sh` target). `VIDEO_CARDS` covers AMD, Intel, nouveau, virgl, vmware and fbdev; Mesa's Intel drivers need `mesa_clc`, so libclc 22.1.8 and spirv-llvm-translator 22.1.8 are pinned to the LLVM slot of C40. `ACCEPT_LICENSE` adds linux-fw-redistributable, intel-ucode, NVIDIA-2025 and no-source-code (precompiled Intel GPU kernels) to @FREE; alsa-firmware (freedist, old sound cards) is left out. The ISO's system image grows by the firmware (measured when built) |
| C54 | Light ISO, desktop from the binhost, publishing | Maintainer's requests (2026-12-20): the ISO stays at or under 3 GB, and in practice under 2 GiB because GitHub limits a release asset to 2 GiB; CI checks this after the boot test. The medium holds **one** system image, `yoicore/yoicore-rootfs.squashfs`, which the live system boots (dracut `rd.live.dir`/`rd.live.squashimg`) and the installer unpacks with `unsquashfs` after checking `SHA256SUMS`. Live-only settings (autologin into the installer, root without a password, hostname, payload link, serial getty) live in the initramfs (`pipeline/dracut/90yoicore-live`) and are copied over the booted root, so they never reach installed systems. As a result, installed systems also carry `yoi-installer`, `squashfs-tools` and `lvm2`. The advina desktop is **not** on the medium, which supersedes C51's binpkgs-on-the-medium: the installer installs `@yoicore-desktop` with `emerge --getbinpkgonly` from the binhost and needs Internet; with no network, the installer's menu offers only the text console. The binhost and the ISOs are the `packages` and `iso-<date>` releases of the development repository `knsumed/yoicore-linux`, public since 2026-12-20, published with GitHub's built-in token and no secret (maintainer's request « sans secret », 2026-12-20; `knsumed/yoicore-releases` keeps only the logo used by the site). Without the maintainer's keys, builds are unsigned: the installer skips the signature check when `SHA256SUMS.asc` is absent and installed systems accept unsigned binpkgs (`docs/publishing.md`); signing comes back by adding the key secrets (`pipeline/publish-release.sh`; flat asset names through the index's PATH field, `tools/binhost_flat.py`; at most 1000 assets per release, so the binhost is split over the releases `packages`, `packages-2` … `packages-28` (12 before 2026-12-23), each with its own index, which `binrepos.conf` lists and Portage and yoi 2 both read; `tools/binhost_shards.py` merges a build into them without dropping other builds' packages). The package sets are built by the binpkg chain (`.github/workflows/binpkgs.yml`, maintainer's request « compile et publie les paquets binaires », 2026-12-21): time-boxed steps from the stage3 that use the published binhost as their checkpoint. Download page: `site/index.html` on Cloudflare Pages (`yoicore.pages.dev`), free and without a payment method. Cloudflare R2 was dropped because it asks for a payment method even on its free tier. This is the maintainer's explicit choice and overrides, for publishing, the brief's rule against proprietary platforms and C52's Codeberg hosting. The recipes are synced from the same repository (C66) |
| C55 | Build defaults learnt from the first binary builds | perl: Configure guesses the syntax of `LC_ALL` with a non-C locale; the stage3 has none, so perl panicked in `setlocale()` under C.UTF-8 (help2man). The ebuild generates one for the build (`LOCPATH`). C: autoconf 2.73 picks `-std=gnu23`, which rejects K&R definitions; `ac_cv_prog_cc_c23=no` in the profile keeps the compiler's default (C17 with Clang 22). A package that needs C23 must ask for it in its ebuild. protobuf 31: `libupb` on, libprotoc does not build without it. `sys-apps/which` joins `@system`, as in Gentoo: build systems call it without declaring it |
| C56 | Packages Clang refuses | Old packages that only GCC accepts are built with GCC (`package.bashrc`, the T1 exception), instead of patching each of them: few users, dead upstreams. Old C with pointer mismatches, implicit `int` or access to ncurses' `WINDOW` gets softer flags (`legacy-c.bashrc`); `gcc-gnu17.bashrc` is GCC without C23; `legacy-cxx.bashrc` accepts `register` and glued literals, `legacy-cxx-cflags.bashrc` does it where C++ files get `CFLAGS`, as in Perl modules. `sys-libs/ncurses[tinfo]` is on, as Gentoo forces it. aee, ee, splitvt and kterm stay broken: they need `struct sgttyb` or `struct termio`, which glibc 2.43 removed |
| C57 | Packages that refuse the whole set | emerge builds nothing when one package fails its `pkg_pretend` or blocks another one. The set builder sets that package aside (`tools/emerge_culprit.py`), builds the rest, then builds it alone with `--buildpkgonly`; blockers stay in force on installed systems. Since 2026-12-23 also for a member of a dependency cycle, or one that needs a package already set aside |
| C58 | Binaries of the base system | What the stage3 brought (glibc, bash, python, LLVM: 334 packages) had no binary package, so a binary-only system could not install or upgrade it. It is rebuilt in the builder from a package list (`--oneshot`) rather than packed with quickpkg, which would drop or leak configuration files changed there |
| C59 | Libraries that a package links to without declaring them | Harmless when compiling, broken on a binary-only system: `tools/binhost_links.py` compares the sonames in the binhost's indexes with the declared dependencies. What it finds is added to `RDEPEND` and `DEPEND` for good, instead of patching each build system to stop looking for the library |
| C60 | Can every published package be installed without compiling | `tools/binhost_deps.py` checks the run-time dependencies of all published packages (version, slot, USE) against what is published. Static check of the indexes: it does not install anything, and does not see file collisions or blockers |
| C61 | Packages that take longer than one CI job | A job lasts at most 6 hours; qtwebengine did not fit in 5 h 15. A chain started with a package list (not a set) that runs out of time saves its compiler cache (ccache, 8 GB at most) as a run artifact kept 3 days, and the next step restores it and starts the list again; finished packages come from the binhost. An artifact rather than the Actions cache, which is small: it would push the stage3 out. Not seen at work yet on 2026-12-23 |
| C62 | KDE Plasma, GNOME, Cinnamon, XFCE, MATE, LXQt | Offered beside advina, all without systemd: Plasma without drkonqi (it needs systemd), GNOME 50 with gnome-session-openrc. Session bus and seats come from dbus and elogind; `sys-apps/dbus` stays without X11 (C41), so the packages that ask for `dbus[X]` (kdesu-gui, ibus, gnome-session-openrc) are edited: that flag only adds the X11 autolaunch of a bus, which elogind sessions have already. Login screens: greetd, or GDM, SDDM and LightDM through `gui-libs/display-manager-init`. `dev-lang/spidermonkey` 140 is allowed LLVM 22 and Rust 1.98, which upstream has not declared (C40). Resolved, none started yet |
| C63 | Hyprland and niri | Maintainer's request (2026-12-23). niri, xwayland-satellite and fuzzel are imported from GURU. Gentoo no longer has Hyprland, and its community overlay is on a host that refuses the build machine, so the 16 Hypr recipes are our own, written from the upstream build files. Without systemd and without hyprpm, which compiles plugins on the user's machine (C50). Sessions run through `dbus-run-session` |
| C64 | Lua 5.5 beside Lua 5.4 | Hyprland embeds Lua 5.5. `dev-lang/lua55` is a static library with its own headers and pkg-config file, not a slot of `dev-lang/lua`: packages that take any Lua would move to a new slot, and the system Lua stays 5.4 (C42) |
| C65 | Rules of the large import | From 2026-12-23, packages of the stable Gentoo tree are imported in bulk by a script that resolves each one first. Refused: a licence that forbids redistribution (the binhost could not publish it), a package that would change an option or a version of the base system for everyone, systemd, the .NET SDK, a second LLVM (C40). Redistributable but non-free licences are accepted one by one in `ACCEPT_LICENSE` (FatFs, fping, JSON, unRAR) |
| C66 | Where installed systems sync the recipes from | The branch `recipes` of the development repository, over git: free, no server, no secret (§6.5). It holds one commit, replaced by a force-push. A growing history would sit in every clone of the source repository, and clients fetch with depth 1 and reset to what they get, so they need none; git still sends only the difference. Measured on 11,050 recipes: 36 MB for the first sync, 52 KB after one recipe changed. `metadata/md5-cache` is in the branch: computing it takes about 11 CPU minutes, seconds when the previous branch's cache is reused. git is on every ISO through `make-iso.sh` and `@yoicore-reference`, not `@system`: the bootstrap would need Rust to build it. Commit signature with S-repo instead of a gemato MetaManifest, because that is what Portage checks for git; off on unsigned builds, like the binpkgs (C54). Replaces the rsync server and C52's Codeberg hosting for the recipes |
| C67 | Recipes ahead of their binaries | The recipes are published at each push, not held back until the binpkg chains, which take days, have built them: holding back would need a state per package that neither side has. The two therefore differ all the time, and it is up to the client not to compile what is not published yet. Portage given binaries and recipes takes the newest recipe and compiles it; given binaries only (`--usepkgonly`), it takes the newest published binary and keeps what has none. Checked with a real index: a package bumped only in the recipes was `[ebuild U]` in the first case and left alone in the second |
| C68 | NVIDIA cards that the driver refuses | nvidia-drivers 595 blacklists nouveau, but its kernel module only drives cards with a GSP (Turing and later) and its probe fails on the others: they had no driver. A udev rule of the package (`81-nvidia-nouveau.rules`, revision -r3 of ours) runs after udev has tried the matching modules and loads nouveau by name, which a blacklist does not stop, when an NVIDIA display device still has no driver. No list of card IDs to maintain; each card is judged alone (hybrid laptops, two cards), nothing happens without an NVIDIA card, and it also covers modules that do not fit the kernel. An import of a new version must keep the rule. Rejected: a choice in the installer (wrong once the card changes). The 580 branch, which supports Maxwell and Pascal, is in Gentoo, but it installs the same files as 595: a second version of the package (against §6.1), 400 MB and another set of kernel modules at each kernel update. Not added |
| C69 | One network manager, Wi-Fi | advina's Wi-Fi page calls `nmcli`: with advina the installer enables NetworkManager (which starts wpa_supplicant through D-Bus) **instead of** dhcpcd, and puts the user in `plugdev`, whose members may add networks. Without a desktop, dhcpcd as before. The ISO gets `net-wireless/iwd` (about 1 MB with its libraries; NetworkManager with nmtui would add 22 MB): iwd and dbus run on the live medium only, `iwctl` joins the network, dhcpcd gets the address, and the installer explains the command. The Wi-Fi password is not copied to the installed system |
| C70 | The Python `yoi` compiles only when asked | `install` and `update` pass `--usepkgonly`; a package without a binary that fits is named, with the exact `--source` command. A silent build of hours is worse than a refusal, and users have no use for a compiler. `update` keeps an installed version whose newer recipe has no binary; a new `@system` package without a binary is left out and named, instead of stopping the whole update. Not `--usepkgonly=n` or `--getbinpkgonly=n` with `--source`: Portage 3.0.83 ignores the ebuilds even then |
| C71 | What `yoi update` pulls and cleans | No `--with-bdeps=y`: on a real ISO system with four programs added it pulled 30 packages (305 MB) instead of 7 (24 MB). The cleanup uses `--with-bdeps=n`, so that build tools do not stay behind without updates, and excludes the running kernel. `--rebuilt-binaries`, because the binhost publishes again under the same version; with timestamp 0, because Portage's default replaces what the user compiled, even by an older version. Limit: a local package of a newer version but built before the published one is still replaced |
| C72 | Import on the CI | `import.yml` runs the import loop (`tools/import_loop.sh`) on several machines at once, over what Gentoo and GURU have and we do not, `~amd64` included. It changes nothing by itself: patches and lists come back as artifacts and are merged, resolved together and pushed by hand. Refused packages and the reasons are in `docs/data/import-refused.txt` |
| C73 | Signing binpkgs that were published before the key existed | `.github/workflows/sign-binhost.yml` signs each release of the binhost with S-pkg (`gpkg-sign`), without a rebuild. A file whose SHA1 is not the one of the index is not signed. A signed file gets a new name (`X.signed.gpkg.tar`), so clients never see an index and a file that disagree. Signing vouches for what our own CI published until now; those builds cannot be checked again |
| C74 | Desktops in the installer | Not advina alone: also GNOME, KDE Plasma, XFCE, Cinnamon, MATE, LXQt, COSMIC, Hyprland, niri, sway, labwc, i3 and Openbox, that is the ones whose session started in the VM test. One table (`DESKTOPS` in `installer/yoi_installer/plan.py`) gives the login screen of each; the packages are `@yoicore-desktop-<name>` plus `@yoicore-hardware`. Wayland compositors get greetd with tuigreet (advina keeps its own login screen) and seatd; the others get GDM, SDDM or LightDM through `display-manager`, and elogind gives them the display, so the user does not join `input`. The default session is written for LightDM and SDDM: SDDM would otherwise offer LXQt users labwc. COSMIC's own login screen is not used: never tested here |
| C75 | Signed package lists, for yoi 2 | HTTPS alone lets whoever controls the host hide updates or offer older signed packages. `pipeline/publish-binhost.sh` signs each `Packages` with S-pkg: `Packages.asc`, armored and detached, uploaded and renamed together with its list. The header says for which release a list is (`YOI_RELEASE`), so that one release's list cannot stand in for another's, and its `TIMESTAMP` always grows (before, it was the time of the build, which could go back). yoi 2 refuses a wrong signature, another release's list, a list older than the last one it accepted from that address, and an unsigned or missing list where there was a signed one; the lists it has stay in use. The last accepted dates are in `/var/cache/yoi/signed`; deleting that file forgets them. A release without a signature is refused since yoi 0.2.0-r3; before, while the releases were being signed, it gave a note. `verify-signature = false` and `--unverified` skip all of this. List and signature cannot be replaced in one step on GitHub: yoi 2 also looks under the `.new` names of the publisher, then asks again after 2 and 5 seconds. Portage and the Python `yoi` ignore the signature and the new header line. Speed: `Packages.sums` in the first release has the SHA256 of every list, so an unchanged refresh is one request; it is not signed, because a false one can only hide changes, which whoever controls the host can always do by serving nothing new (no freeze protection). GitHub's redirect names the stored file, so the same address is the same file and the second request is skipped. Downloads: 8 s to connect (was 20), 15 s without a byte (was no limit), then two more attempts, also after a cut in the middle of a file |
| C76 | `yoi` is the Rust program | Maintainer's request (2026-12-24): installing as on Arch, and faster. `app-admin/yoi` 0.2.0 installs the Rust program as `yoi`; the Python front-end is `app-admin/yoi-source` (command `yoi-source`), and `yoi ... --source` hands the whole command to it, so compiling stays possible (C70). `yoi update` also brings the recipes and sets up to date: it asks git for the commit of the branch `recipes`, at the same time as the package lists, and lets Portage sync (and check its signature) only when it changed; a failure there is a note, as the packages have their own signatures. It removes nothing by itself but old kernels (C114), unlike yoi 0.1, and says how many packages nothing needs; the running kernel is never one of them. The installer installs the desktop with it |
| C77 | Watching for new versions and security holes | Maintainer's request (2026-12-24): one person cannot follow 20,000 recipes by hand. `.github/workflows/watch.yml` runs `tools/watch.py` every day: each recipe against the newest version of its slot in Gentoo and GURU (they follow the authors of the programs), the kernel against kernel.org's list of its branch, every version against Gentoo's security advisories. It changes nothing: an update is imported, built and tested as before. A run fails, and GitHub sends its email, only for an advisory, the kernel or a short list of exposed packages (`URGENT`); the rest is in the report. Limits: a hole without a Gentoo advisory is seen only as a newer version; the few recipes from other overlays, and our own, are not compared; GitHub stops scheduled runs after 60 days without a commit |
| C78 | Kernel modules follow the kernel | `USE=dist-kernel` in the profile (2026-12-24): a package with a module built from outside the kernel depends on `virtual/dist-kernel` of the exact version. Without it, a new kernel was installed beside a module for the old one, and an NVIDIA system started without its driver. The kernel, `virtual/dist-kernel` and every package that inherits `linux-mod-r1` are therefore rebuilt together at each kernel version; until all of what a system has is published, `yoi update` keeps the old kernel and says so |
| C79 | Usual install scripts run once, by yoi itself | Each script run through Portage's `ebuild` costs about 1 s, and most only refresh a cache (menus, icons, file types, schemas, fonts, udev). yoi recognises scripts made only of these calls of the eclasses and refreshes each cache once, after the last package, if a package has files there (2026-12-24). Any other line in a script and Portage runs it as before. VLC, OBS and GIMP, already downloaded: 11.6 s before, 5.7 s after; same menu, file type and image loader caches. |
| C80 | Flatpak works from the start | The maintainer asked for it (2026-12-24): the installer adds `sys-apps/flatpak` to every desktop, the package brings Flathub's address and signing key (`/usr/share/flatpak/remotes.d`, key valid until 2027-06-14: refresh the file before. Flatpak reads it once, so the install script gives the key to computers that have Flathub already, and the daily watch says when Flathub has a new one), and `USE=flatpak` in the profile gives the software centres of GNOME and KDE their Flathub part. The sandbox needs no setuid program: the kernel's user namespaces do. `yoi update` leaves Flatpak applications to `flatpak update`. |
| C81 | Owners go by name | yoi gives a package's files to the users and groups with the names they had on the build machine, as Portage does (2026-12-24). It took the numbers before: with another numbering, a setuid program could belong to the wrong group. |
| C82 | One Portage for all install scripts | yoi starts Portage once and forks it for each script that C79 does not cover, instead of starting it each time (2026-12-24). The postinst of a package that replaces none runs in the background, in the same order; an upgrade, a removal or a preinst waits for those before it. C79 now also reads `if use`, `has_version`, `optfeature`, `elog` and functions of the script itself. Portage's checks after preinst and postinst (`sfperms`, `suid_scan`, QA) are left out: they belong to the build machine, and packages with usual scripts never had them. The scripts are not run in parallel: Portage's `ebuild-locks` forbids it. VLC, OBS and GIMP (187 packages, already downloaded, in memory, no signature check): about 32 s before, 10.4 s after; pacman on the same machine takes 8.2 s for its 305 packages |
| C83 | yoi faster than pacman | What it took (2026-12-25), all without changing what is installed: a tree made with the old and the new yoi has the same 202,270 files. (1) Checksums and CONTENTS are made while unpacking, in the worker threads; the workers may be 256 MB of packages ahead, so that a big one does not stop the rest. (2) Portage reads its configuration once and filters the saved environment inside the running process; after a postinst nothing is saved, so `environment.bz2` in `/var/db/pkg` stays the package's own. A variable that a preinst or postinst sets is therefore not known to a later prerm or postrm; the lists of the xdg and gnome2 eclasses, the known case, are replaced by yoi's own refresh of those caches. (3) Portage is started ahead when four packages or more have scripts. (4) Installed packages are read by several threads, `yoi list` reads directory names only, `yoi owner` and removals only the lines of CONTENTS with the names they need. (5) `ldconfig` runs only if a `.so` file came or went. (6) Our fontconfig no longer sleeps two seconds at the end of `fc-cache`. VLC, OBS and GIMP: 13.5 s before, 5.1 s after, with signatures checked; pacman 14.4 s, or 9.3 s without its signature checks. Not faster than pacman: the first download of the whole package list, 18 MB uncompressed |
| C84 | Which build stays on the binhost | A build job works on the recipes it started with and may publish many hours later; the newest build won, so a late one could bring an old version back (tintii, 2026-12-25). Now `pipeline/publish-binhost.sh` reads the ebuilds of the main branch at that moment: a version that main has wins, then the higher version, then the newer build. Going back to an older version on purpose works by putting it on main |
| C85 | All package lists in one download | A full `yoi refresh` made about 110 requests (28 releases, list and signature, each with GitHub's redirect) for 20 MB of text and took 1.34 s; `pacman -Syy` needs 1.15 s. Now `pipeline/publish-binhost.sh` also puts `Packages.tar.zst` in the first release: every `Packages` and `Packages.asc` as they are, 2.6 MB with zstd -19. **Not trusted and not a second source of truth**: yoi takes a list from it only if its SHA256 is the one in `Packages.sums`, then checks signature, release and date exactly as for a list from its release (C75); in every other case (no such file, older than the lists, a wrong signature, lists being replaced) it asks the releases as before. A list and its signature are in one file, so they cannot be from two moments. yoi fetches it at the first refresh, beside `Packages.sums`, and later when more than two lists changed; for one or two the lists themselves are smaller. Chosen over a `Packages.zst` in each release, which keeps all these requests. `Packages` stays as it is for Portage and older versions of yoi; a publisher from before this deletes the file as unknown, and the next one makes it again. It takes one more of the 1000 assets of the first release (`PEAK` 994). While lists are being replaced, one that came this way is downloaded again even if it did not change: it has no tag of its own. Measured against GitHub, 11 runs each in turn: 1.34 s before, 0.74 s after (the transfer of pacman's databases alone, with curl: 1.11 s); local server with 50 ms per request: 1.40 s and 0.59 s. **Descriptions**: Portage writes none into `Packages`, so `yoi search` found names only; `tools/binhost_shards.py` now adds `DESC` from the recipe to every entry without one (19,386 of 19,864) |
| C86 | One initramfs for an update | A new kernel with new firmware made the initramfs five times (2026-12-25): the script of the kernel, then those of linux-firmware and intel-microcode, each for the old and the new kernel. yoi now runs these scripts (packages with the `dist-kernel-utils` eclass) after all others, the kernel's own last; in the ones before it, `dist-kernel_reinstall_initramfs` does nothing. Without a new kernel, the last firmware package makes them, once for each kernel. The kernel's script is unchanged and still fails aloud; until it has run, GRUB starts the old kernel with its old initramfs, which stays without the new microcode while a newer kernel is there. Where yoi cannot keep Portage running (C82), each script makes its own as before. The installer lets `installkernel` work in its chroot while it installs a desktop: the drivers can bring a newer kernel than the ISO's |
| C87 | Commands read only what they need | Every command read and copied the whole package list (13 MB, 20,000 packages) and 12 files of each installed package (2026-12-25). Now `index.bin` starts with the names and the place of each package, and a package is read when it is asked for; `/var/cache/yoi/installed.bin` keeps the fields of the installed packages, each valid while its directory has the same inode and change time (Portage's own cache works the same way; one changed less than three seconds ago is not kept). Only root can write it; without it, or if it is damaged, the packages are read as before. `yoi install` checks the signature of each package when it arrives, while others are still downloaded, the biggest first; nothing is installed before all are right, as before. Instructions run, before and after: `search vlc` 508 to 35 million, `info vlc` 510 to 31, plan of `install vlc` 541 to 66, `refresh` without the network 892 to 597 |
| C88 | The ISO has the published builds, and no compiler | The image came from the stage3's own builds: the first `yoi update` of a new system replaced 312 unchanged packages (462 MiB) and named 110 unneeded ones, Clang among them (2026-12-26). `make-iso.sh` now runs `yoi remove --unneeded`, `yoi update` and `yoi check` in the image. `--source` installs the compiler when it is asked for (C70). It needs the network and the signed binhost: an unsigned test build skips it. `FEATURES=buildpkg` is gone from the client settings: Portage refused to install the unsigned package that it had just made, so `--source` always failed on a signed system |
| C89 | SDDM shows its login screen on tty7 | With X11 it took the first free console, whatever `SDDM_INITIAL_VT` says. When it starts before the text logins that is tty2, where agetty then writes its own login: text on the screen and a keyboard that does not answer, seen on a laptop with KDE (2026-12-26). One line of `gui-apps/sddm` changed. LightDM, GDM and greetd use tty7 already. `LATE_GETTY` in `tests/vm/desktop-test.sh` brings about the bad order |
| C90 | Xorg drives Intel GPUs since generation 4 (2006) with its own modesetting driver | It tried the abandoned `xf86-video-intel` first for all of them, which no VM test can exercise. The patch is Debian's; older GPUs keep that driver |
| C91 | Straight to the login screen after the installation | The maintainer asked for it (2026-12-26). The interactive installer restarts the computer by itself after 15 seconds (Ctrl-C stays in the live system; an installation from an answers file never restarts). In UEFI mode it makes a boot entry `yoiCore` before the others and removes its own earlier ones: GRUB is only at the fallback path `EFI/BOOT/BOOTX64.EFI`, so a medium that was still plugged in started again. A firmware that refuses the entry is no failure. With BIOS nothing can be registered: the message asks to remove the medium. `tests/vm/desktop-test.sh --login` now also requires that sound, Wi-Fi (WPA) and Bluetooth work for the user without any setup, on virtual devices (all desktops of the installer; found: PipeWire was built without Bluetooth and without its ALSA plugin, blueman and Pantheon's daemon switched Bluetooth off when a session began without an adapter, and ten X11 window managers and dwl started no sound); `tests/vm/e2e-install.sh` boots the installed UEFI system with the ISO still plugged in. The kernel's drivers are those of Fedora's configuration and the firmware comes with `@yoicore-hardware`, but real chips are not tested |
| C92 | `yoi update` leaves out what was only built again | The maintainer's report (2026-12-27): an update listed the whole system. A package published again with the same version counted as an update, as with Portage's `--rebuilt-binaries`. On a system one week old that was 304 of 443 packages. A later build of the same version now counts only when its options (`USE`), slot, dependencies or libraries (`REQUIRES`, `PROVIDES`) changed; the resolver still takes any later build that a new library needs. Consequence: a fix reaches users only with a new revision of its recipe, which was the rule already. `yoi --reinstall update` takes every later build; `make-iso.sh` uses it (C88). The recipes are synced after the packages, with a message: the first sync of a new system is 89 MiB and 104,682 files, and the update waited for it in silence. A change of a set therefore counts at the next update. On a terminal `yoi list` also counts the packages installed and those on GitHub |
| C93 | The clock sets itself | Nothing set the clock of an installed system, nor that of the live medium, where a wrong one makes HTTPS fail and so the installation of a desktop. chrony is in the system image and its service runs on both. The time servers are those of the public pool (`2.pool.ntp.org`, the zone with IPv6), not Gentoo's vendor zone that the imported recipe set. Systems installed before are not changed: `docs/user-guide.md` gives the commands |
| C94 | A removed desktop goes completely | `yoi remove @yoicore-desktop-cinnamon` beside KDE left 96 packages of Cinnamon that `--unneeded` did not name (found from the maintainer's laptop, 2026-12-27, where an update brought Cinnamon back). libnotify needs `virtual/notification-daemon`, whose list knew Cinnamon but neither Plasma nor GNOME; and yoi counted every installed member of a `\|\|` group as needed. Now the list has the desktops that show notifications themselves, and a group that something needed already answers keeps nothing more; when nothing answers it, all its installed members still stay. Checked in a chroot of the ISO with KDE, Cinnamon, advina, GNOME, XFCE and LXQt: nothing is called unneeded after an installation, `yoi check` is clean after each removal |
| C95 | What a computer for every day needs | The maintainer's request (2026-12-27): usable every day like Fedora. Compared with it, a fresh KDE could not find a printer of the network, open an Android phone or a Windows share, make an exFAT or NTFS stick, open a password-protected zip file, change the time zone in its settings or show Chinese text; it had no swap, and no cron daemon ran the weekly jobs. `@yoicore-daily` (in `@yoicore-hardware`, so with every desktop) brings all that and the installer enables avahi, CUPS (which finds the printers itself: cups-browsed crashed in the test, and had remote holes in 2024), ipp-usb, zram swap (half the memory, 8 GiB at most) and cronie (weekly TRIM). The settings are in the packages: `nsswitch.conf` by nss-mdns, zram by zram-init. cups, gvfs, kio-extras and ark get the options for it. The installer offers every time zone. `desktop-test.sh --login` prints on a network printer it was never told about. Fedora's still missing: installation beside Windows, a firewall that is on |
| C96 | Disk encryption, and an installer that says what it does | The maintainer's request (2026-12-27). "Disk encryption: yes" makes a 1 GiB ext4 `/boot`, which GRUB reads, and the root file system in LUKS2 (cryptsetup's defaults); dracut asks for the password at each start with the layout chosen in the installer. The password holds ASCII only: another reading of an accent would lock the disk for good. TRIM passes through, as on Fedora. No hibernation: swap is in memory (C95). The review of the installer also changed: each step, its time and the last message are on the screen (it was empty for the whole installation); a failure goes back to the menu with the choices kept; downloads are tried three times, and the package list is fetched before the disk is erased; the live medium is not offered as a target; a slow cable no longer means "no desktop", and "connected" means a default route; a name of the system (`games`, `video`) is refused before the disk is erased. Wi-Fi: the list opens at once when iwd has it (4 to 8 s before), nothing blocks the screen, and the live system has no Wi-Fi power saving and no ARP probing |
| C97 | `yoi update` offers what a set of the user gained; VLC and logrotate in `@yoicore-daily` | No desktop but Xfce could open a film or a song, and the systems already installed would never have got VLC. Compared before and after the new recipes, so a package the user removed does not come back (Portage's `@world` would bring it back). The CJK font's own configuration is on, before `65-nonlatin.conf`: Japanese and Chinese had the Korean shapes |
| C98 | Flathub programs feel at home | Nine known Flathub programs, installed and opened on four desktops (2026-12-28), showed three faults. Chrome became the default browser of Xfce and advina by being installed: `firefox-bin` now brings `/usr/share/applications/mimeapps.list`. VS Code asked for the password of a new keyring: `gnome-keyring`, opened by the login password, quits after two minutes when the desktop does not call it (only GNOME, MATE and Unity do); ours stays. Steam warned that it may not use `/dev/uinput`: `games-util/game-device-udev-rules` (Valve's rules) is in `@yoicore-daily`, so the user of the active session may make virtual input devices, as with Fedora's `steam-devices` |
| C99 | Going back after a bad update | The maintainer's request (2026-12-28). The installer makes a 1 GiB ext4 `/boot` and the Btrfs subvolumes `@` (the system), `@home`, `@log`, `@flatpak` and `@snapshots`; btrfs is now its default. `yoi update`, after the signature check and before the first change, keeps `@` as the writable snapshot `@snapshots/N` and the files of `/boot` in `/boot/yoi/N` (hard links between versions, never to the files in use), and writes `/boot/grub/custom.cfg`: GRUB's menu starts any of them. `yoi rollback N` makes version N the system again and keeps the current one as a new version; until the restart, `/run/yoi/going-back` tells this state from a version started from the menu; started from a version, `yoi rollback` keeps it, and install, update and remove refuse. Five versions at most, fewer when `/boot` or the disk is short; if none can be kept the update says so and goes on. `/` has no `subvol=` in fstab, the kernel's command line names it. Not `snapper` with `grub-btrfs`: they do not keep `/boot`, and yoi knows when an update starts. `yoi install`, `remove` and `emerge` keep no version. What is outside `/home`, `/var/log` and Flatpak goes back too, databases and containers in `/var/lib` included |
| C100 | Administrator windows take the user's password | Found on 2026-12-28 by a USB test that hung: polkit asked for root's password, as in Gentoo, but our installer locks root, so no password was right in any desktop. `sys-auth/polkit` -r4 makes the group `wheel` its administrators, as sudo does here |
| C101 | `yoi` alone; no `emerge`, no compiling, no recipes on an installed system | The maintainer's request (2026-12-28). Removed: `yoi --source`, `yoi setup`, `app-admin/yoi-source`, git and the 750 MB of recipes. `app-misc/yoicore-sets` brings what `yoi` reads: sets, profile, engine settings. Portage's commands are in `/usr/lib/yoi`, outside `PATH` (§10); an update of an older system leaves two small scripts for the `yoi` that is running, and the next update removes them with the recipes. Names and logos of Gentoo, and the Google and Mozilla keys issued to it, are out of 28 packages. What stays, on purpose: the authors' names in each recipe (the GPL requires them), the credits on the site's wiki page, and internal names that programs depend on (`sys-apps/portage`, `/etc/portage`, `/var/db/pkg`, `gentoo-functions`). A set or profile change now needs a new revision of `yoicore-sets` |
| C102 | Kernel settings for a desktop | The maintainer's request (2026-12-29): less delay, no crash. With `yoicore-branding` -r3, on the kernel there is: full preemption, `bfq` on hard disks, small and early writes, swap settings for zram, no NMI watchdog, `max_map_count` and `split_lock_mitigate` for games. With the next kernel version (`vanilla-kernel/files/yoicore.config`): 1000 Hz instead of 300, full preemption built in. Not in a revision of 6.18.71: its modules would be exchanged under the running kernel, and those of other packages (NVIDIA, VirtualBox) are built for 300 Hz. Left out because they can break something: LTO, patched schedulers (zen, BORE), processor protections off, overclocking |
| C103 | An ISO is offered only after its tests | The first `iso-20261229` could not install: the installer still called `env-update` from `PATH` (C101). It was the latest release before any test ran. A new ISO is now a pre-release, and `install-test` with its default seven tests makes it the latest one. `yoi-installer` -r15 and `openrc-settingsd` -r1 call `/usr/lib/yoi/env-update`. |
| C104 | Names and messages of another distribution | Visible files of our packages carry no Gentoo name: `/etc/yoicore-release`, `/etc/ssh/*_config.d/9999999yoicore*.conf`, `/etc/bash/bashrc.d/10-{color,title}.bash`, `/etc/sddm.conf.d/01yoicore.conf`, `pipewire-launcher`; `pkg_preinst` moves the old file, so a change by the user stays. What package scripts print goes through `__yoi_messages` in the engine (`portage` -r5): a line with the name is left out, `emerge X` reads `yoi install X`. `yoi configure NAME` runs the first setup of a package (`emerge --config`: mariadb, postgresql, waydroid). `gentoo-functions`, `/etc/clang/gentoo-*.cfg` and copyright lines stay: internal, or required by the licence. A package that another one needs is never deleted from the binhost, with or without a recipe. |
| C105 | Maintainer's answers of 2026-12-29 | KDE Plasma is the desktop the installer proposes first (advina stays in the list; `@yoicore-desktop` is unchanged). The installer joins a Wi-Fi network that hides its name. The Eye of Ra replaces the penguin of LFS everywhere. Decided, not made yet: installation beside Windows, firewall on by default (done: C106), an easier way back after a bad update, a welcome program (updates, programs, games, way back; its entry answers "yoi" in the menu), a wallpaper by default (done: the Eye of Ra on black in KDE Plasma, GNOME, Cinnamon and MATE, and a black, grey and white global theme for KDE, for who has not chosen another). The wiki of the site has several pages. Kept: installer in English, time zone chosen by hand, no notice of updates, Steam from Flathub |
| C106 | Firewall | `ufw`, in `@yoicore-daily`; the installer enables it with every desktop. Incoming connections are dropped except SSH (nothing listens until `sshd` is started), DNS and DHCP (virtual machines, containers, shared connection), KDE Connect and LocalSend; mDNS, DHCP and ping are open in ufw's own rules, and answers to discovery (SSDP, WS-Discovery, NetBIOS) come in on ephemeral ports. Forwarding stays accepted, reverse path filtering is loose (VPNs), nothing is logged. The rules are ordinary ufw rules, `ufw delete` removes them. ufw rather than firewalld: no daemon, and it is what Plasma's firewall page was built for. Systems already installed get the package with the update, not the service. An installation without a desktop has no firewall |
| C107 | Welcome program | `app-admin/yoi-welcome` (`welcome/`), as in the mock-up the maintainer approved: home, updates and the way back, apps, games, repair, help; black and white, English. Python and Qt widgets (PyQt6) rather than Kirigami, to look the same on every desktop. In `@yoicore-daily`; opens by itself at the first login only, not in advina, which has its own. In the menu it answers to "yoi", with its pages (desktop actions). The window runs as the user; `yoi-welcome-helper` does the work of the administrator through pkexec and takes only fixed actions: look for updates (no password for the user in front of the screen, as PackageKit does), update, install packages by name, go back, repair. Flathub's programs are installed by the user, as before. Searching looks in the list of programs, then in all of yoi without libraries. Closing the window does not stop an installation, nor does logging out: the helper reads what yoi prints to its end |
| C108 | Installation beside Windows | Decided in C105. For a chosen disk, the installer offers its largest unused region besides "erase the whole disk", which stays the default; `mode = "free-space"` in an answers file. Only with UEFI, GPT, an EFI partition already there and 16 GiB in one piece; otherwise it says why not. **No partition of another system is resized, formatted or deleted, and no file is written in one:** Windows shrinks itself, and yoiCore makes a second EFI partition of its own (512 MiB), because that of Windows is often 100 MB and shared with its start files, and ours holds only GRUB (kernels are in `/boot`), so `BOOTX64.EFI` replaces nobody's. `sfdisk --append` adds the partitions with explicit start and size; right before, the SHA-256 of the table is compared with the one shown to the user, and sfdisk refuses a region that is not free. The new partitions get their unique IDs from the installer, and every later step uses `/dev/disk/by-partuuid`, never a number. After a failure those IDs, and nothing else, are deleted: the disk is as before and the same choice works again. Windows in GRUB's menu is a fixed entry (`/etc/grub.d/35_windows`, by the UUID of its EFI partition, which is mounted read-only once to look for `bootmgfw.efi`), rather than os-prober, which looks into every partition at each new kernel. It is looked for on the other internal disks too, also when a whole disk is erased. Since C156 the other Linux systems are in the menu too, and the file is `35_other-systems`. Not done: a choice between several regions (manual partitioning does it). Eighth case of `install-test`: `windows` |
| C109 | Faster `yoi install` | Measured on 164 packages (three desktops), already downloaded: 26.7 of 28 s were 78 install scripts, one after the other. Now: (1) a script that only calls the script of its eclass is followed into it (up to 8 deep), so the COSMIC packages need none; (2) groups and users of `acct-group` and `acct-user` are made by yoi itself, with the same `groupadd`/`useradd` arguments as the eclass, only if the script is exactly the eclass's and the name is not there yet; everything else, and every update of such a package, still runs the script; (3) in the scripts that do run, refreshing the icon, desktop, MIME, schema, pixbuf and GIO caches does nothing, because yoi does it once at the end; (4) a package is unpacked as soon as its own signature is checked, while others are still downloaded. **Still no file is put in place before all of them are here and right**; an update that keeps the version of now unpacks after that, to not be in it; (5) `syncfs` on the file systems of the system replaces `sync`, which also waited for a copy to a USB stick; (6) what the scripts leave in `/var/tmp/portage` is deleted. Result: 28 to 30 s before, 6 to 7 s now; GNOME with its download 21 s before, 16.5 s now. The whole file trees after installing (both sets) and after removing two desktops again, old yoi against new: the same files, owners, modes and contents, but for time stamps, caches with times in them and (6) |
| C110 | "Desktop" and "This PC" in the window "yoi" | Asked for on 30 December. *Desktop*: twelve of the installer's desktops, a button "Use it" for each. The root helper takes only these names (always with the password), updates the system first (on btrfs this keeps the version of before), installs the set next to the other desktops, then does what the installer does for its login screen: SDDM, GDM, LightDM or greetd with its session chosen, the other login screen no longer started. Nothing is removed; a `config.toml` of greetd that differs is kept as `config.toml.old`. A test compares the names, login screens and sessions with those of the installer. If the installation fails, the login screen is not touched. *This PC*: processor, graphics card with its driver (`lspci`), memory, free disk space, system, desktop, and a button that copies it for who asks for help; no name, address or serial number. The case `advina` of `install-test` changes to KDE, GNOME, XFCE, COSMIC, sway and back, and waits for each login screen |
| C111 | glibc stays on 2.43 for now | 2.44 became stable upstream on 30 December, and the daily watch called it urgent. Our 2.43-r8 has the same security repairs (28 CVE numbers in its patch set, CVE-2026-136270 among them). The watch now asks for a newer revision of the version we have, or says that it is no longer repaired; the move to 2.44 comes with a rebuild of the base system. Upstream's revision numbers count: do not give glibc a revision of our own |
| C112 | An update that was cut short is finished | Found by a review on 30 December: after a power cut, btrfs had the names of new files but not their contents, package entries included; `yoi check` saw nothing, and a cut during the last scripts left a new kernel out of `/boot` while `yoi update` said that all was up to date. Now: (1) before the first change, yoi writes `/var/lib/yoi/unfinished` (with `fsync`): the packages of the plan with their slots, and the number of the version kept before. It goes after the last `syncfs` if all went well; after an error that yoi survives, only the number and what is not certain stay, and so does a kernel, module or firmware package whose last script failed: each `yoi update` installs it again until the script works. (2) While it is there, `yoi update` says so and installs these packages again, which also runs their scripts, unless a newer one takes their place or they are no longer installed; one that the repository no longer has gets a note, and a successful update ends it. A configuration file of these packages that is empty, though the package has something in it, is damage and is installed again, with a note. `yoi install` does this only for the packages it is asked for, and points to `yoi update`: it must not become a full repair, nor hide that one is needed. (3) Such an update keeps no other version: five tries pushed out the last good one. A system restored by `yoi rollback` has the file only if it was itself interrupted, without the number. (4) On btrfs, `flushoncommit` is on while packages change, set with `fsconfig`, which leaves every other mount option alone, and only if the root is itself a mount point. A killed yoi leaves it on until the restart or the update that finishes the work, which knows from the file that it was yoi. Measured on 120 packages (324 MiB) on a fast virtual disk: no difference for 7 s updates, 52.4 against 51.8 s for a long one; after a cut at 52 s, 23 empty file lists before, none now. (5) `yoi rollback` asks only for the room on `/boot` that it needs, not for the 3 GiB of an update: it deleted the other versions, then refused. (6) The downloads of a run are deleted when it succeeds, are never kept in a version, and `yoi clean` also deletes them in versions made before, and says how much the disk really gained. Not a subvolume of their own: after a rollback nothing could be written there |
| C113 | More hardware and safer defaults | Every desktop gets the drivers of older printers (Gutenprint with its CUPS driver, HPLIP, brlaser, SpliX), `usb_modeswitch`, `dnsmasq` for the Wi-Fi hotspot (NetworkManager starts it), fingerprint readers, screen rotation, `switcheroo-control` and the boot program of fwupd; and a scanning program: Skanlite in KDE Plasma, since Skanpage needs qtwebengine, Simple Scan elsewhere. Ten wrong passwords in a row lock an account for one minute; it was three within 15 minutes for ten minutes, and the lock screen never cleared the count. New home folders are private (0700). The language page of KDE Plasma edits `/etc/locale.gen` and runs `locale-gen`. The ISOs up to 2026-12-30 gave every computer the same `/etc/machine-id`: an update of D-Bus replaces that one value. Not chosen: thermald (no gain was measured), brightness of external screens by DDC/CI (Plasma has a software slider) |
| C114 | Old kernels go, sets offer once, a hold holds the kernel, a published file keeps its name | Second review, 30 December. (1) Every kernel version is a slot of its own and no package owns its files in `/boot`: after some months no earlier version could be kept, then no kernel fitted. `yoi update` now removes old kernels: the running one stays, and the newest two that have their kernel and initramfs in `/boot` (Fedora keeps three in all), and one that is held, named in `world` or needed by a package. None goes when the one that runs is not one of the installed ones (a chroot from the ISO, a hand-made kernel): which of them works is not known. `yoi remove --unneeded` follows the same rule. A kernel that an interrupted update installed does not count as one of the two. It happens before the version of now is kept, so `/boot` has room for it, and with it the kernels that stay have their files for sure: the new one is not made yet. `yoi update` and `yoi remove` then delete the `vmlinuz`, `System.map`, `config` and `initramfs` of our kernels that are not installed (`-dist` releases only, never the running one, nor one whose modules are there), and make GRUB's menu once, whenever it names a file of our kernels that is gone: so also after a run that was cut there. Not in the kernel's `pkg_postrm`: it runs from the installed copy, so not for the kernels already there, and also when a version is installed again. When even deleting all earlier versions would not make enough room on `/boot`, none is deleted. (2) `/var/lib/yoi/set-members` lists the members of the user's sets that were offered or installed, so an interrupted update does not lose the offer of C97. A system without the list gets a note with the names under `--yes` (the window "yoi"), and one question otherwise: yoi cannot know what the user removed. A member that cannot be installed is named with the reason and does not keep the others away; with the list it is offered again later. `yoi remove @set` forgets the members that no other set has. (3) `yoi hold` also refuses a new slot when the slot is the version itself, as for kernels; other packages may get another slot. (4) `binhost_shards.py` gives a file whose name a release already has for other contents a name with its checksum, so the published list stays true during the uploads; when a download does not match the list, yoi fetches the list again and starts over once. (5) yoi waits for btrfs to free a deleted version only when the room is needed; it took half a minute for each |
| C115 | KDE Plasma: what a whole day needs | KWin is built with its screen locker: without it, the Wayland session never locked, not even after sleep. `kde-cli-tools` comes with the workspace, or `xdg-open` fails. Pictures of iPhones (HEIC), JPEG XL and RAW open, PDF files have previews, iPhones and cameras appear in Dolphin, OpenVPN connects, and six languages are spell-checked. The NVIDIA card is open to every account, NVIDIA's own default, instead of the group `video`: accounts made in the settings of the desktop are not in it. The VM test of KDE locks and unlocks the screen |
| C116 | Window managers lock the screen | Before sleep and after 10 minutes, by an autostart file in the recipes of `swayidle` (Wayland) and `xss-lock` (X11), with the exact names of the sessions that have no locker of their own. Hyprland starts `hypridle`; dms locks by itself. Miracle locks before sleep only (Mir has no idle protocol), Wayfire too, and Qtile on Wayland not at all. A configuration already copied to the user's home stays as it is |
| C117 | Scripts learn which version they replace | Found when a computer refused SSH after an update of OpenSSH. Portage's `ebuild` command looks for the replaced version in the vdb, where the new one already is when `pkg_postinst` runs: `REPLACING_VERSIONS` was the new version itself, also at a first installation, and what recipes do for an update (restart sshd, convert files, tell the user) was skipped. yoi gives the right version to its script server. The updates made before yoi r26 are not repeated |
| C118 | Updates that wait say why, programs come after the update, packages can be renamed | Second review, 30 December. (1) One program that left the repository, or was not built again yet, stopped the update of all that shares a library with it, and yoi said "everything is up to date". It now ends with one line: how many updates have to wait, for which package, and what to do; the window "yoi" shows it. Only the first package found for each update is named: the next one comes after it. (2) A new program is built for the libraries of now, and its dependencies do not tell when the installed ones are too old: the window updates before it installs, and `yoi install` in a terminal says how many updates are waiting (worked out while the package comes: 1.5 ms more, or 20 ms when some wait). (3) Flatpak fetches the NVIDIA part only for the driver that runs: after an update of the driver, the window names the new one too in `FLATPAK_GL_DRIVERS`, and the old one so that it is not removed. (4) `profiles/moves`, shipped by `app-misc/yoicore-sets`, lists packages that got another category or name, as `profiles/updates` in Gentoo (`move` only). yoi installs the new name in the place of the old one, in one step, and renames it in `world`, `set-members` and `hold`. A line does nothing until the package list has only the new name, and must be published before that: yoi reads the installed file. `tools/watch.py` reports the moves upstream. (5) The window starts libvirtd with Virtual Machine Manager |
| C119 | What a second hunt found missing in everyday programs | FFmpeg with NVENC, x265, SVT-AV1 and vidstab; OBS with computer sound and webcams; Audacity with MP3 and FFmpeg; GIMP and Krita with WebP, HEIC and JPEG XL; HandBrake with its window; GTK programs with printers; Dolphin with file details and tags; LibreOffice, Firefox and Thunderbird in about 45 languages; KDE with KDE Connect, a screen reader, an on-screen keyboard and SSH keys remembered for a session. The installer adds the input method of Japanese, Korean and simplified Chinese (Fcitx; IBus where GNOME's settings know it). COSMIC asks before the power button switches off and goes to sleep by itself; power menus call `loginctl`. Left out: `plasma-firewall` (needs systemctl) and sharing folders from Dolphin (needs a Samba set-up) The list of binary releases (`binrepos.conf/yoicore.conf`) now belongs to `app-misc/yoicore-sets`: before, an installed system could never learn of a 29th release |
| C120 | Programs that open files of strangers follow their authors | LibreOffice, Zen and Waterfox had public security holes, and the watch (C77) said nothing: Gentoo and GURU were late too. `tools/watch.py` now compares these three with their authors' own lists (`AUTHORS`), always urgent; GStreamer is in `URGENT`. LibreOffice exists only as the binary package, on the newest branch, with GTK 3: nobody updated the source build, so it and its language packages are gone, and `profiles/moves` gives its users the binary. GStreamer moves as one family (1.28); `gst-plugins-bad[vaapi]` replaces gst-plugins-vaapi. OpenEXR stays on branch 3.3: same library number, no rebuild of its users. Limit: when an author's page cannot be read, the watch run fails without a report. |
| C121 | Window managers have a panel, and notifications go away | Window manager sessions show a panel with a clock and a tray. session-autostart (x11-misc/xsession-dbus) starts tint2 for cwm, pekwm and herbstluftwm. For xmonad it starts x11-wm/xmonad-yoicore, compiled by us with xmonad-contrib (xmobar and trayer), because the default xmonad leaves no room for a panel; a user's own xmonad.hs still wins. dwl starts waybar. bspwm's polybar waits up to 10 seconds for sound. mako closes notifications after 10 seconds; critical ones stay. Waybar's power menu calls loginctl, without hibernation. The nm-applet icon is hidden in COSMIC and Dank Material Shell (environment name `dms`), the blueman icon in Dank Material Shell. Print, brightness and media keys work in i3, Print in Hyprland. Configurations already copied to a home stay unchanged. |
| C122 | Programs from small collections say what they need | The recipes now declare what the program needs at run time, not only at build time (Vorta, Steam Tinker Launch, nyx, OpenRefine, the account of the Trezor bridge and others). nyx also gets a one-word repair for current Python. OpenRefine is pinned to Java 21, the newest its upstream supports; Vicuna takes Java 17 or later and opens java.awt, without which it cannot save settings. AutoKey no longer installs its Qt program: PyQt5 is not in the repository. fan2go, swapspace and noip-duc have OpenRC services under supervise-daemon, enabled by the user; noip-duc exports /etc/default/noip-duc (mode 0600), because the program reads only its environment. D-Bus starts system76-power at the first call. |
| C123 | The other desktops as complete as KDE; no user in the group `input` | Corrects C51: with greetd the user joins `seat` and `video`, not `input`, whose members read every keystroke; seatd opens the devices. Older installations are told in the user guide, not changed. `kernel.nmi_watchdog` is set by tmpfiles (`w-`), because sysctl fails on a read-only key even with "-". The icon `yoicore` has a dark square; the transparent logo stays in `/usr/share/yoicore`. WebP, HEIC, AVIF and video previews for GTK desktops come with `@yoicore-session-base`; Budgie lists them itself; our libheif adds a thumbnailer file for MATE. Orca is in the sets of GNOME, Cinnamon, MATE and COSMIC, off until asked for. `/etc/profile.d/yoicore-ssh-agent.sh` starts one SSH agent per user in graphical sessions; GNOME, MATE and KDE have their own. |
| C124 | The watch sees testing versions | `tools/watch.py` (C77) also compares with the newest `~amd64` version of the slot: urgent for `URGENT`, otherwise listed under "Newer, still testing in Gentoo". Imports still prefer stable (C45). `AUTHORS` (C120) gains Calibre, Blender (4.5 only) and OpenSSL (3.5 only, because Gentoo tests OpenSSL 4 in the same slot). `REPAIRED_HERE` names a version whose recipe carries the security repairs itself: its successor is listed and does not fail the run; our next version is urgent again. Calibre stays on 8.15.0 with a hand port of the fixes of 9.2 to 9.12, because 9.x needs new packages. Limit: a new hole in Calibre does not fail the run until 9.x is in. |
| C125 | Security updates, and services that work at once | curl, Python, tiff, mbedtls 3.6, MediaInfo, runc, containerd, crun, haproxy, valkey and redis follow their security releases; library names stay the same, so their users are not rebuilt. libvirt stays at 12.6.0 with one upstream commit (CVE-2026-18917), because a new version means rebuilding everything tied to it. `docker` brings `docker-cli`. `/var/spool/cron` is 0751, so `crontab -e` works without the group cron; cronie corrects installed systems, because yoi sets a directory's mode only when it creates it. The Samba service names the missing `smb.conf`. qBittorrent has its web interface and `qbittorrent-nox`; `/etc/conf.d/qbittorrent` says where the first password is. vsftpd ships a configuration: users of the computer only, passive ports 40000 to 40100. |
| C126 | A new system can compile with every language | Packages are built with Clang, but a system has Clang only when asked. Languages that remember their compiler (Go, Python, Ruby, Perl, R, OCaml, GHC with hsc2hs) and the default $(CXX) of make name cc, c++ and ar; their recipes stop if a Clang name is left (stored-cc.eclass). OCaml is edited in place at the same length, to keep its checksums. So our gems and the C parts of our OCaml and Haskell packages are compiled with GCC. tests/portage/c-extensions.sh builds one C extension per language. GCC has OpenMP. pinentry-qt, pinentry-gnome3 and git-gui are separate packages: gnupg and git bring no desktop libraries to a console system. yoicore-branding puts ~/.local/bin in PATH, sets 524288 open files as hard limit and loads ntsync. Arduino IDE 2 replaces 1.8.19. The recipe of GHC compares the ABI of its libraries with the published ones, because 970 packages depend on it. |
| C127 | Server and game programs work right after the installation | Apache: the profile sets APACHE2_MODULES (the modules of its own httpd.conf, http2, and proxy modules for php-fpm); a list there replaces the recipe's defaults. Caddy: the Caddyfile is checked as the server's user, because log files made by root would stop the server; a wrong Caddyfile stops the start. Lutris: the Games page uses Flathub, which brings 32-bit graphics libraries; the package accepts 64-bit Vulkan alone, so 64-bit games get DXVK, 32-bit ones have no host driver. RetroArch: retroarch.cfg points to /usr/lib/libretro and /usr/share/libretro/info; no downloader of cores. Wine: wine-desktop-common has fixed links in /usr/bin and its own wine.desktop, because env.d is read only at login. |
| C128 | yoi: a damaged package entry stops every command that reads the entries, except its repair | Found by a review on 30 December: a few bad bytes in one file of /var/db/pkg blocked all of yoi without naming the package, the advised repair included. Reading the file loosely everywhere is no answer: with a garbled RDEPEND, `yoi remove` took away a library that the damaged package needs. So only `check` and `--reinstall install` go on, and the others name the package and the repair. A SLOT that is itself damaged is taken from the package list, else the repair would install another version beside the damaged one. In the same way, a nearly full disk no longer costs the last earlier version: it holds almost nothing of its own, so deleting it frees nothing. When /boot is short it still goes, because there it does free room. An update that meets a file collision still stops instead of skipping the package: blockers may be removed already, and later packages could take files of the skipped one. |
| C129 | The installer verifies the medium before it changes the disk | The signature and the checksum of the system image are checked before the first step that touches the disk: a bad USB stick must not cost the user the old system. gpg runs with `--ignore-time-conflict`, because a computer with an empty clock battery and no Internet has a date before that of the key; a changed file is still refused. Space held by a partition named `yoicore-root` is reported with its size and never freed automatically: it may be a working yoiCore. |
| C130 | Printers that need files of their maker | Foo2zjs is in every desktop, without HP's firmware and without the colour profiles of the makers (upstream lists them outside the GPL): colours are not corrected, and the owner of a LaserJet 1000 to 1020, P1005 to P1008 or P1505 adds the firmware file, which udev then sends at each power-on. HPLIP keeps the entries that say "requires proprietary plugin": without them the printer program silently picks a similar, wrong driver. HPLIP has its scanner part, but not `snmp` (net-snmp and avahi for Python): older HP devices scan on USB only. foo2zjs does not depend on foomatic-db-engine: its own PPDs are enough, and the engine would bring the whole foomatic-db to every desktop. The serial ports of USB boards are open to the user at the screen (uaccess, in yoicore-branding) instead of a group to join; USB modems are included. |
| C131 | KDE's system monitor: old copies of its pages are set aside, `gpu/all` always exists | Closing the window writes every page with a table to `~/.local/share/plasma-systemmonitor`, and such a copy comes before ours: whoever had opened the program once kept the page with "Applications view is unsupported" (it needs systemd's user sessions) after every update. A copy of `overview.page` or `applications.page` that still asks for the list of applications is now renamed to `.old`. ksystemstats offers `gpu/all` without a supported card too; the page showed an error without it. The service now sees the network cards when it starts, not half a second later (a race that fast computers lost: "Networks" empty and the error again), and a pattern that matches nothing, as offline, is no error. `desktop-test.sh` opens the program twice, with an old copy in place, and asks for every sensor that the page names. |
| C132 | The publisher and GitHub's cache | A download address of GitHub can give the version before for some minutes. On 30 December a publisher read such an old index, took the files of the publisher before it for files that no index lists, and deleted them: six packages, `yoi` among them, were announced and missing for half an hour. Now each index is compared with the SHA-256 that the release states for it, and read by its number if it differs; without a match nothing is changed. An entry whose file is missing counts as not published: the next publisher that has the file brings it back, else the entry goes. |
| C133 | Fewer and quicker install scripts | Measured on a real update of 82 packages (850 MB, already downloaded, in memory): 22 to 24 % less time (32.5 s before, 25.4 s after on a busy machine); most of it was install scripts, one after the other. Now: (1) yoi knows which version a package replaces, so it reads more scripts itself (C79): tests on the replaced version, `tmpfiles_process`, `systemd_reenable`, `return`. A script with anything else in it still runs in the engine. Checked against bash with 1335 packages: the same calls. `systemd-tmpfiles` runs in the queue of the scripts, because it may need the users that they make. (2) The engine does once, before it forks, what each script repeated: locale and lock tests, a copy of the settings; the saved environment is unpacked once. (3) The icon caches are made at the same time, and all caches while the last scripts (modules, initramfs) run. (4) `eselect-postgresql` -r2 asks `realpath` once for each directory, not for each link in `/usr/bin`: 14 s before, 3 s after. Signatures, checksums, the order of the steps, the version to go back to and the finishing of a cut update did not change. The file trees are the same as with the old yoi, but for time stamps, random values, logs, and `environment.bz2` in `/var/db/pkg`, which stays as published where the engine no longer runs. |
| C134 | A smaller and earlier desktop download | On a home connection the installation time is the download: 1967 MiB for KDE Plasma, now about 1087, or 1449 with an NVIDIA card. The installer takes `@yoicore-hardware` only when a graphics card of NVIDIA is there, else `@yoicore-hardware-common`. The first set must keep the driver: installed systems have that set, and `yoi remove --unneeded` would otherwise remove their driver. The wallpaper collection of Plasma is no longer in the KDE set. Noto CJK has Regular and Bold only, Noto has no condensed, semi-bold or extra weights: the same characters, 263 MiB less. Builders compress with zstd -19. The download starts beside `unsquashfs`: the live system has the packages of the image, so its own yoi finds the same list. The files go to the new disk through a private mount, never into memory. It is stopped when the unpacking ends, because yoi unpacks packages while it downloads the others: waiting for the whole download saved nothing. yoi therefore continues a cut file (`.part`, HTTP Range); checksum and signature are checked as before. At 100 Mbit/s this saves 13 of 139 seconds. A failure there is only in the log: the install step downloads again and shows the error. |
| C135 | The login screen comes before network, Bluetooth and printers | OpenRC starts services one by one, and the login screen waited for NetworkManager (up to one second), cupsd and six others: 1.4 s in a chroot with the real programs, 0.13 s now. The scripts `display-manager` and `greetd` say `before net ufw bluetooth cupsd ...`; these services stay enabled and start behind it. The old order stays when users or files may come from the network: a network file system or `_netdev` in fstab, or ypbind, autofs, openvpn or sssd enabled. For this `openrc` -r3 has a patch: 0.64 never looked at files named with `config`, so the saved order survived a change of fstab or of a runlevel. udev does not wait for the graphics driver, which the slow services had hidden: `display-manager-setup` waits for it, 10 seconds at most and only while udev is busy; greetd needs it too. Installed systems get this with an update, unless their owner changed the script. Known effect: at shutdown the network stops just before the session. Rejected: a runlevel of its own (it would change the runlevels of installed systems) and `rc_parallel` (OpenRC warns of lock-ups). `desktop-test.sh --login` writes `start.log` and fails if the login screen waited or a service behind it is not up. |
| C136 | Menu entries and sessions | An entry whose command is missing gets the upstream build option, the right name or the missing small dependency (also polkit for entries that start pkexec); it is removed when it can never work here (systemctl, startkde, GNOME on X11, programs upstream dropped), because the login screen and the menu offer everything that is installed. |
| C137 | Plain command names | One version per package, so a command that a recipe installs only with its version also gets the plain name: by eselect in the install script where the recipe calls it (Wine, PHP, PowerShell, Guile, Unison, Lua, PostgreSQL), else by a link in the package (valac, gmt, scribus, crawl, esbuild, binwalk, blender, myodbc-installer). Names that upstream itself writes with a number stay. If two packages want one name, the less known one is renamed (gmaptool), not blocked, so that all sets install together. |
| C138 | One program, one recipe; one command, one package | Two recipes for the same program collide and one of them ages: the better one stays and `profiles/moves` renames the other on installed systems. Unrelated programs with the same command: the popular one keeps the name, the other gets its own (`tsp`, `go-task`, `rage-player`) when somebody may want both, else a blocker, so that yoi says it before the download and not after it. A blocker on a package of the base system is no answer: nobody could install the other one, so its command is renamed (`q-dns`) or the recipe goes (`hardlink`, `vlock`) |
| C139 | OpenRC is the only init system of the installer | Maintainer's choice (2026-12-31), asked again with runit and systemd as options. 839 recipes install OpenRC services and 316 published packages build differently with systemd: a second init needs its own services or a second binhost, and every desktop tested again for each. `runit`, `s6` and `dinit` stay installable as tools. |
| C140 | The engine is `app-admin/yoi-engine`; settings, lists and logs are in directories of `yoi` | The maintainer's request (2026-12-31): the word "portage" reminds of Gentoo. `sys-apps/portage` got the new name through `profiles/moves` (installed systems) and `profiles/updates` (Portage on the build machine). An installed system has no account for it: `yoicore-sets` gives the engine a `make.conf` with user `root`, `/var/cache/yoi` as work directory and no logs. `/etc/portage`, `/var/lib/portage` and `/var/log/portage` became `/etc/yoi`, `/var/lib/yoi` and `/var/log/yoi`. `yoi` reads the new place first, then the old one. Nothing is moved while an older `yoi` may still run: the update that brings the new packages leaves the old list of servers where it was, and the next `yoi update` moves the rest by renames (`new_places`), each of which may be the last before a power cut; settings without use (`package.use`) go to `/etc/yoi/old`. A `yoi` before r27 does not know `moves`, and each may meet both names in the list: so `sys-apps/portage` and its account stay published, without a recipe, for as long as `yoi` and the others that need the engine accept both names (`\|\| ( app-admin/yoi-engine sys-apps/portage )`, which `tools/binhost_shards.py` counts as a need). Such a computer gets the new `yoi` first, which then replaces the engine, because the new one blocks the old name. An earlier version of the system (C99) has its own old `yoi` with its own old files. What stays, on purpose: `/usr/lib/portage`, `/usr/share/portage` and the Python module `portage` (inside the engine; packages import it, and an older `yoi` starts it by these paths), the category `app-portage`, the account in the templates of `baselayout` (the build machine needs it), `/etc/portage` on the build machine, authors, licences and the credit. |
| C141 | A service that works once started, but only for this computer | Found in the service review (2027-01-01). A program that gives a shell or a database to whoever connects listens on `localhost` until the owner changes it (`ttyd`, HyperSQL); a password is made per system at installation, never shipped (`bareos`). Amarok keeps its collection in the embedded server of MariaDB, so there is no service to set up. `baselayout` puts `.config` and `.local/share` into `/etc/skel`: several programs fail when they are missing. |
| C142 | The virtual machines of the tests have a watchdog that cannot restart them | `-global ICH9-LPC.noreboot=true` in `tests/vm/desktop-test.sh`. The kernel feeds the chipset's watchdog (iTCO), but after sleep QEMU's is no longer fed and restarted the machine a minute later, under every desktop. The installed system is unchanged: `iTCO_wdt` loads as in the upstream kernel. |
| C143 | The signing key file holds the signatures of every year | A renewal (`--quick-set-expire`) replaces the signature that binds a subkey, and yoi judges a package at its own date: with the new signature alone, every package signed before the renewal is refused. `export-public.sh` therefore merges all kept `files/yoicore-*.asc`; none of them may be deleted. Two renewals are tested in `tools/tests/test_export_public.py`. |
| C144 | Sleep | While yoi installs, it holds elogind's `sleep` lock, since Plasma and GNOME sleep after 15 minutes without a key; with these desktops a laptop that is closed meanwhile may stay awake until the end. Hibernation is off in elogind (`/etc/elogind/sleep.conf.d/20-yoicore.conf`): with a swap file it was offered, but nothing read the image at the next start. XFCE sleeps when the lid is closed (upstream only locks the screen), LXQt stays awake beside an external screen and locks on Wayland too. |
| C145 | advina without systemd | Its source stays as the maintainer writes it. The package adds what is missing around it: `swayidle` locks the screen before every sleep (a closed lid does not go through advina's menu), and `/usr/libexec/advina/systemctl`, which only advina has in its `PATH`, hands Sleep, Restart and Shut down to elogind and answers whether Bluetooth runs. No `systemctl` for everybody: programs take it for a sign of systemd. |
| C146 | MATE and Cinnamon lock before every sleep | `mate-screensaver` held the sleep "to lock the screen" and then did not: only MATE's own menu locked. Our patch locks there, unless the user switched the lock off. Cinnamon can, but upstream leaves `lock-on-suspend` off: it is on here. `desktop-test.sh` rehearses a sleep with the kernel's `pm_test`, which leaves the virtual graphics card on, and fails when a large desktop does not lock or the password does not open it. |
| C147 | GNOME's Secure Shell switch is hidden and autosuspend is not started by itself | GNOME Settings can switch SSH only through systemd: the switch did nothing and showed "off" while sshd ran. The row is hidden; the user guide gives the two commands. autosuspend gets an OpenRC service, not enabled: its example checks would send a computer in use to sleep. A PDF opens in the document viewer, not in Firefox, where a desktop has one. |
| C148 | The root file system is mounted shared, and a renamed package blocks its old name | `/etc/init.d/root` runs `mount --make-rshared /`, as systemd does: docker refused containers that mount the host with `rslave`. The installer therefore mounts `/dev`, `/sys` and `/run` of the new system as `rslave`, or unmounting them would unmount those of the live system. A package renamed in `profiles/moves` must have `!OLD-NAME` in `RDEPEND` (a test checks it): without it, a computer that was not updated for months stopped at a file collision. `yoi` keeps an old PostgreSQL server while its data is there. |
| C149 | The recovery entry opens a shell without a password when root has none | The installer locks root by default, and sulogin then refused: the entry "recovery mode" led nowhere. `sulogin --force` opens the shell; a root password is still asked for. It gives nothing new to somebody at the keyboard, who can edit the GRUB line already; the disk encryption protects against that. |
| C150 | Programs get the options without which they are of no use | The recipes leave many options off, for people who choose them one by one when they compile. Here nobody can choose: a music player without its formats or an office suite without its programs is a defect. `package.use` switches them on (Deluge, Calligra, MOC, Audacious, EasyTAG, Mixxx, K3b, ScummVM, Octave, Emacs, FreeCAD, R with plots). R was headless before the desktops existed. |
| C151 | NTFS through ntfs-3g | udisks tries ntfs-3g before the kernel's ntfs3: that one refuses a disk that Windows did not close cleanly, and udisks then gives up. Slower for large copies. |
| C152 | KDE's look goes all the way | Chosen by the maintainer (2027-01-02): black and white like the window "yoi". The colour scheme takes its greys (#0c0c0c, #141414, #1a1a1a) and white for what is chosen; the start of Plasma shows the Eye of Ra and a ring; the menu button too (the default icon is changed in plasma-desktop, so that whoever chose another keeps it). Plasma's login screen has no settings of a user: `GreeterEnvironment` of SDDM points it to our colours, for it alone. Who uses KDE already gets the colours and the button with the update; the start picture after `rm ~/.config/kdedefaults/package`. Icons of programs keep their colours |
| C153 | Volume, brightness, media and Print keys in every desktop | The maintainer's request (2027-01-02): every desktop and window manager works out of the box. `desktop-test.sh --login` now presses volume, mute and Print, and wants a window for Wi-Fi and Bluetooth, in all 45. Sound, Wi-Fi and Bluetooth worked everywhere; the keys did nothing in most window managers. X11: one `sxhkd` with `/usr/share/yoicore/keys.sxhkdrc`, started through `/etc/xdg/autostart` by `xsession-dbus` five seconds after the window manager, because X gives a key to the first that asks: keys that the window manager or the user chose stay theirs. Wayland has no such thing, so dwl, labwc, mango, Miracle, river and Wayfire get them in their default configuration (Wayfire listened to KEY_PRINT, which no usual keyboard sends). Homes that already have a configuration keep it. GNOME had a real fault: GNOME Shell ran on GDM's private bus and gnome-settings-daemon on the user's |
| C154 | Packages bring the MD5 of their files; yoi writes the files itself | The maintainer's request (2027-01-02): a faster yoi. Measured on 307 packages (372 MiB, 74,000 files and directories, in memory, 4 processors, without install scripts). (1) The tar crate looked up every directory above a file again for each file: 1.77 million `readlink` calls, now 41 thousand. yoi writes usual files, links and directories itself, only below directories that it made in the same run (so never through a link of the package); everything else still goes through the crate. (2) The MD5 for CONTENTS is made while the file is written, not by reading it again. (3) One thread begins with the biggest package. (4) The list of who owns which file is read without the sums in it. Together 8.1 s before, 7.0 s after, with half the work of the kernel; the two trees are the same, with owners, modes, dates, attributes and CONTENTS. (5) MD5 was then a third of all the work, and every computer worked out the same sums. The builders now put them in the signed metadata (`yoi.md5`, from the `bashrc` of `images-step.sh`, 0.1 to 0.4 % more to download), and yoi takes them: a package is unpacked in about half the time (qtdeclarative 0.50 to 0.27 s, vlc 0.23 to 0.10 s). A package built before, or a file with a strange name, is hashed as before; `yoi.md5` does not go into `/var/db/pkg`. (6) Only the icon themes that files came into or left get a new cache, as with pacman's hooks; before, every theme did, and the two of KDE took half a second at each program with an icon. One small program (featherpad), five times each: installed in 0.67 s before and 0.28 s after, removed in 0.49 s and 0.11 s, with the same caches. Not taken, because the profile shows nothing to gain: another memory allocator, another hash function for the tables |
| C155 | Options that a program needs to be usable | Tenth search for faults (2027-01-02): every published program was compared with the options of its recipe. 709 packages lacked a window, a usual file format, hardware decoding, a sound or printer backend or a module that other distributions have. They are on now, at the end of `package.use`. Refused: options that only add weight, another server or a library that nobody maintains. Recipes changed because they would not build: missing `autoconf-archive`, `help2man` or `llvm-runtimes/openmp`, the old Berkeley DB in GnuCOBOL. Checked: the whole list resolves, and about 290 of the packages were built in a test system; the rest is built by the binhost for the first time. Left for their next version, because the download or the build is very large, or for a decision: `media-gfx/netgen` (gui jpeg python); `dev-qt/qtbase` (accessibility brotli); `dev-qt/qtdeclarative` (accessibility); `dev-qt/qtwebengine` (accessibility screencast geolocation vaapi pulseaudio); `kde-plasma/kwin` (gamepad accessibility); `games-action/supertuxkart` (wiimote); `games-strategy/0ad` (editor); `www-client/firefox` (pulseaudio); `www-client/mullvad-browser` (pulseaudio); `app-emulation/virtualbox` (pulseaudio); `net-im/telegram-desktop` (webkit); `sci-libs/proj` (curl); `sys-apps/xdg-desktop-portal` (geolocation); `sci-ml/pytorch` (onednn openblas); `kde-plasma/kwin-x11` (accessibility). Until `dev-qt/qtbase` has `accessibility`, a screen reader does not hear Qt programs |
| C156 | Manual partitioning; dual and triple boot | Asked by the owner (2027-01-02). In **Disk**, a third choice opens a list of the partitions: `cfdisk` (already there with util-linux) changes them, then each gets a use: `/`, `/boot`, `/boot/efi`, `/home`, `swap`, or none. `cfdisk` writes when the user says so there: the only writing before `YES`, and the installer says it. Nothing else changes before Install; the SHA-256 of the table is compared as in C108. Only partitions with a use are formatted, all named in the summary and in the last question. `/boot/efi` (vfat) and `/home` (ext4, btrfs) can be kept; `/` and `/boot` are always formatted. A kept `/home` gives its owner's number to the new user of the same name. On a kept EFI partition GRUB goes to `EFI/yoiCore`, and `BOOTX64.EFI` is only written if there is none, because it can start another system. btrfs and encryption still need a `/boot` apart; encryption covers `/` only, and the summary says so. Also in BIOS mode (GPT with a BIOS boot partition, or MBR). One disk at a time, no LVM or RAID. In an answers file: `mode = "manual"`, `[disk.partitions]`, `keep`. **Menu:** the script that looked for Windows now also takes `EFI/NAME/grubx64.efi`, `shimx64.efi` and `systemd-bootx64.efi` of the EFI partitions of the internal disks: GRUB starts their own loader, so each system keeps its kernels and options. Still no os-prober. Not found: a system in BIOS mode, one with only `BOOTX64.EFI`, and one installed after yoiCore (the computer's boot menu starts them). Ninth case of `install-test`: `manual` |
| C157 | Updates without a human | Asked by the owner (2027-01-02): yoiCore must not get old when nobody works on it. `auto-update.yml` runs every night on GitHub, with no secret that was not there before. **Plan** (`tools/auto_update.py`): the "urgent" and "newer version" lists of the watch (C77; versions that Gentoo only tests are not taken, except the urgent ones); for each, a three-way merge of our recipe, the one it was made from and the new one, a resolution check, then up to 48 packages (a release of KDE alone may be larger). Each of our own patches is tried on the new source: kept when it applies, dropped when its authors have it now, else the update is refused; only in KDE, where one of 200 programs would hold back all others, it is left out and noted at the end of the recipe. A KDE release, or the kernel with its virtual, is one update; an update takes along the newer versions it needs, and new revisions of the packages built for its old subslot (at most 120). **Build:** two rounds of 290 minutes on up to four runners, which never see the signing keys: nobody has read the code that runs there. **Gate:** refused when a package was not built, or when a published package would lose a dependency or a library; the next attempt then builds that package again too. **Sign:** on a machine where no build ran. **Try** (`tests/vm/candidate-test.sh`): an installed system with KDE and the published versions takes the new ones with `yoi update`; programs and Python modules that started before must still start, the system starts again, `desktop-test` passes. **Publish:** only then, recipes to `main` and binpkgs to the binhost. `main` comes first: if the publication fails, the next plan sees recipes that are not published and builds them again. Failures wait 14 days in `maintenance/held.tsv`, a newer version is tried at once; when the whole system fails, the updates of that night are spread over the next seven, so that one of them cannot stop the others. `maintenance/by-hand.txt` is what the robot leaves alone: toolchain, glibc's version, Qt, GNOME's major version, the engine, logins, GRUB, accounts, advina. `monthly-iso.yml` makes an ISO every month; it is offered only if the nine installations pass (C103). **Not done:** moving to a new kernel branch, renames and removals upstream, versions of testing packages, a build that needs more than ten hours; the watch still lists them. **Risk:** nobody reads a change before computers get it, so a fault that no test sees is published; `yoi rollback` undoes it on a computer, disabling the workflow stops the robot. The signing subkeys still need their owner (until 2027-12-24) |

---

## 17. Risks and open questions

| Risk | Impact | Mitigation |
|---|---|---|
| glibc cannot be built with Clang | toolchain not "pure LLVM" | GCC exception (T1); recheck at J2 |
| Portage from stage0 is impractical | +4–8 h per bootstrap | fallback ADR-3 (full LFS ch. 8) |
| LLVM build time on 2 vCPU | J2 slips | binpkg cache; build once, reuse |
| Portage's `mtimedb` or `emerge.log` format changes | fallback ladder parse errors | isolated parser, fail-safe (§10.4) |
| One-version repository vs overlays | overlay deps not resolvable | documented limit (T2) |
| Thin qcow2 growth | false "disk full" | `discard=unmap` + `fstrim` (T5) |

**Open questions** (defaults are applied until they are answered):

1. Real vCPU/RAM of the build VM. Default: 4 vCPU, 8 GB.
2. Must the install-test VM fit inside the 60 GB? Default: no (C17).
3. License of the branding artwork. Applied: CC BY-SA 4.0 (C31); the maintainer may change it.

---

## 18. References

- Linux From Scratch (SysV): <https://www.linuxfromscratch.org/lfs/>
- Package Manager Specification: <https://projects.gentoo.org/pms/>
- GLEP 74, full-tree verification using Manifest files:
  <https://www.gentoo.org/glep/glep-0074.html>
- Portage `make.conf(5)`, `binrepos.conf` and `repos.conf` man pages
- x86-64 psABI micro-architecture levels:
  <https://gitlab.com/x86-psABIs/x86-64-ABI>
