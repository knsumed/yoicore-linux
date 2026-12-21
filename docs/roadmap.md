# yoiCore-linux — MVP Roadmap

| | |
|---|---|
| Status | **v0.2**: J0 passed (under TCG); tooling for J1.5, J2.3 and J3.6 ready; the pilot (§3) has not run yet (progress: §2.1) |
| Horizon | 13 weeks (W1–W13), one maintainer |
| Companion documents | [`architecture.md`](architecture.md), [`test-plan.md`](test-plan.md) (to be written) |

Weeks are relative: W1 starts when the `build` VM described in
architecture §13 exists. Every *(est.)* figure is replaced by a measured one
as soon as it is available. Measurements are recorded in this file, and the
history is kept in git.

---

## 1. Principles

1. **Measure before widening.** Nothing beyond the 20-package pilot is built
   until the pilot results (§3) are recorded and the W4 gate (§2, J1) passes.
2. **Long builds run in the background.** LLVM, GCC and the kernel compile
   for hours *(est.)*. `yoi` and the installer are written during those
   builds, which is why J3 overlaps J1/J2.
3. **Every criterion can be checked by a command.** The command is given
   next to the criterion. A criterion without a command is not done.
4. **Scope is cut, not the calendar.** If the schedule slips, the order of
   cuts is fixed in §5.

---

## 2. Milestones

```
Week     1   2   3   4   5   6   7   8   9  10  11  12  13
J0      ███
J1          ███████████  ◆ W4 gate (pilot results, go / no-go)
J2                      ███████████
J3          ·······███████████████████
J4                                  ███████████
J5                                              ███████
Buffer                                                  ███
```

### 2.1 Progress (2026-12-18)

Only criteria that were actually run are marked **PASS**. "Tool ready" means
the check exists and was exercised on a stand-in, not on the real target.

| # | State | Evidence |
|---|---|---|
| J0.1 | **PASS** | `qemu-img info`: `virtual size: 60 GiB`, `file format: qcow2` (`tests/vm/create-build-vm.sh`) |
| J0.2 | **PASS** | disk size 1729 MiB → 6850 MiB after writing 5 GiB → 1679 MiB after `rm` + `fstrim -av` (drop 5171 MiB ≥ 4 GB) |
| J0.3 | **PASS** | `bootstrap/check-host.sh` exits 0 in the build VM (`e2e-bootstrap.sh --only check`) |
| J0.4 | **PASS** | §3.1 filled |
| J1.1–J1.4 | **running** | on GitHub Actions runners with KVM (architecture C36): `.github/workflows/bootstrap.yml` chains 5-hour steps through the Actions cache. Chain 50393301005 (2026-12-18): LFS stage0 complete in 94 min (build started 21:40, `portage` phase reached 23:15 UTC), then `emerge --version` failed: Portage's scripts call `python`, which LFS does not install; fixed with a `/usr/bin/python` → `python3` link in stage0. Failed steps now keep their checkpoint, so a fix resumes at the failed phase. Chain 50409245817 (2026-12-19): stage0 again in ~95 min, then the `fetch` phase failed on a build-time cycle (the host resolves without `package.provided`); fixed by fetching the whole resolved graph package by package. A local dry run of the next phases then found that the stage3 would have had no glibc/bash and that Python 3.14 was never built (architecture C48); fixed before the CI got there |
| J1.5 | tool ready | `pipeline/gpkg_verify.py`: a Portage-signed GPKG is valid, tampered copies fail (test plan U-PIPE-2, I-6) |
| J2.3 | **PASS** (rule C32) | `make pkgcheck` at dee88b6 (all sets of §4.2, cli-extra, office and av included; bash 5.3 in PATH for EAPI 9): 0 blocking errors; 1301 NonsolvableDepsInStable and 222 PkgMetadataXmlInvalidPkgRef counted |
| J3.1, J3.3, J3.4, J3.7 | **PASS** (mocks) | `make test` |
| J3.6 | package ready | `yoicore-test/fail-on-v3` dies with `-march=x86-64-v3`, builds with `-march=x86-64` under real Portage; the `yoi` ladder on it needs a stage3 (I-3) |
| J4, J5 | harness only | self-test with a stand-in ISO (test plan H-1..H-3) |

### J0: Foundations (W1)

**Deliverables:**

- the repository tree (architecture §3.1);
- the QEMU harness in `tests/vm/`;
- the `build` VM: Debian stable, 60 GB thin qcow2 with `discard=unmap`.

| # | Criterion | How to check |
|---|---|---|
| J0.1 | `build` VM has a 60 GB **virtual** disk in qcow2 | `qemu-img info build.qcow2` → `virtual size: 60 GiB`, `file format: qcow2` |
| J0.2 | Space is given back to the host after deletion | write 5 GB, delete, `fstrim -av`: `qemu-img info` "disk size" drops by ≥ 4 GB |
| J0.3 | Host meets LFS host requirements | `bootstrap/check-host.sh` exits 0 |
| J0.4 | VM resources recorded | `nproc`, `free -g` copied into §3.1 below |

**Compile time:** none.

### J1: LFS stage0, Portage, pilot batch (W2–W4)

**Deliverables:**

- `bootstrap/` builds stage0 (LFS chapters 5–7) with a single command;
- Portage runs inside the stage0 chroot;
- the 20 pilot packages are built as signed GPKG packages;
- `pipeline/measure` records the build data.

| # | Criterion | How to check |
|---|---|---|
| J1.1 | stage0 builds unattended | `bootstrap/build-stage0.sh` exits 0, no prompt; log in `bootstrap/logs/` |
| J1.2 | Portage is usable in stage0 | `chroot stage0 emerge --info` exits 0 |
| J1.3 | Sandbox is enabled after bootstrap | `emerge --info \| grep FEATURES` contains `sandbox usersandbox` |
| J1.4 | 20 pilot packages built | `ls $PKGDIR/*/*.gpkg.tar \| wc -l` ≥ 20 |
| J1.5 | Every binpkg is signed | `pipeline/gpkg_verify.py --key public.asc $PKGDIR` reports 20/20 valid |
| J1.6 | Pilot results recorded | §3.2 filled with measured values, none left as "—" |
| J1.7 | **W4 gate** | the extrapolation (§3.3) shows peak ≤ 54 GB (60 GB minus 10 % margin): **go**. Otherwise apply the smallest reduction from architecture ADR-5 and record it here. |

**Compile time *(est., 4 vCPU)*:** stage0 1–2 h; pilot 6–10 h (GCC and
LLVM dominate).

### J2: stage3, repository, signing (W5–W7)

**Deliverables:**

- the `::yoicore` repository holds the whole reference set (§4);
- the single profile;
- the stage3 tarball, with Clang as the default compiler;
- a signed rsync snapshot;
- the binhost.

| # | Criterion | How to check |
|---|---|---|
| J2.1 | Reference set resolves | `emerge -pe @yoicore-reference` exits 0; no masked or missing atom |
| J2.2 | Reference set size within scope | named reference packages (§4 table) between 50 and 100; the runtime closure measured by `tools/runtime_closure.py` is recorded in §4.1 and fits the 54 GB gate *(see §4 note)* |
| J2.3 | Repository is consistent | `make pkgcheck` reports 0 errors (warnings allowed), except the two classes counted under architecture C32 |
| J2.4 | Clang is the default compiler | in stage3: `portageq envvar CC` → `clang` (`emerge --info` does not print CC); GCC exceptions listed in `package.env` |
| J2.5 | stage3 produced | `stage3-yoicore-<date>.tar.zst` exists; `tar -tf` contains `usr/bin/yoi`, `usr/bin/emerge` |
| J2.6 | Repository signature enforced | `emaint sync -r yoicore` succeeds; after editing one file on the rsync server, it **fails** |
| J2.7 | Binpkg signature enforced | a binpkg with a corrupted signature is rejected by `emerge --getbinpkg` |
| J2.8 | Reproducibility measured | `tools/repro-check` report added to §3.4 (indicator, not a gate) |

**Compile time *(est., 4 vCPU)*:** `@system` 4–8 h; LLVM toolchain 3–6 h
(reused from the pilot cache where possible); rest of the reference set
3–6 h.

### J3: `yoi` v0.1 (W3–W8, in parallel)

**Deliverables:** `yoi install`, `yoi remove`, `yoi update`, `yoi search`
and `yoi setup`, with built-in help, the fallback ladder and tests.

| # | Criterion | How to check |
|---|---|---|
| J3.1 | Unit tests pass without root or Portage | `cd yoi && pytest` exits 0 on a non-Gentoo host |
| J3.2 | Command mapping fully covered | `pytest --cov=yoi.commands` reports 100 % line coverage |
| J3.3 | No resolver code | `pytest tests/test_no_resolver.py` passes (static import check) |
| J3.4 | Help is complete | `yoi --help` and `yoi <cmd> --help` exit 0 for all 5 commands |
| J3.5 | Real-system behaviour | in a stage3 chroot: install, search, then remove `app-editors/nano`; `yoi update --pretend` exits 0 |
| J3.6 | Fallback ladder works | test package `yoicore-test/fail-on-v3` (fails unless `-march=x86-64`) installs after one fallback step; the `package.env` entry is written |
| J3.7 | Policy refusal | `yoi remove sys-libs/glibc` exits 2 without calling `emerge` |

**Compile time:** none beyond J2 (tests use mocks and the binpkg cache).

### J4: live ISO and TUI installer (W8–W10)

**Deliverables:**

- `pipeline/iso` produces a hybrid ISO;
- `installer/` provides the interactive TUI and the answers-file mode.

| # | Criterion | How to check |
|---|---|---|
| J4.1 | ISO boots in BIOS mode | `tests/vm/boot-iso.sh --bios`: serial console shows the login prompt in ≤ 120 s |
| J4.2 | ISO boots in UEFI mode | same with `--uefi` (OVMF firmware) |
| J4.3 | ISO size bounded | ISO ≤ 1.5 GB |
| J4.4 | ISO signed | `gpg --verify SHA256SUMS.asc` and `sha256sum -c` pass |
| J4.5 | Plan logic tested without disks | `cd installer && pytest` exits 0 |
| J4.6 | 4 install combinations | answers files {ext4, btrfs} × {BIOS, UEFI}: each installed system reboots to a login prompt |
| J4.7 | User and sudo | in each installed system, `sudo -l -U <user>` lists `(ALL) ALL`; `root` is locked (`passwd -S root` → `L`) |

**Compile time *(est.)*:** kernel 1–2 h; ISO < 0.5 h.

### J5: end-to-end tests and documentation (W11–W12)

**Deliverables:**

- the three mandatory end-to-end tests (architecture §14) automated;
- the reference set installed through `yoi`;
- user and developer documentation.

| # | Criterion | How to check |
|---|---|---|
| J5.1 | Bootstrap test | `tests/vm/e2e-bootstrap.sh` from an empty 60 GB disk to stage3, exits 0 |
| J5.2 | Install test | `tests/vm/e2e-install.sh` exits 0 for the 4 combinations |
| J5.3 | Package test | `tests/vm/e2e-packages.sh`: every package of the reference set is installed and removed through `yoi`, once from binpkg and once from source (`--source`) for the 20 pilot packages |
| J5.4 | Disk constraint respected | peak guest usage ≤ 54 GB and qcow2 "disk size" ≤ 60 GB over the full J5.1–J5.3 run (from `measure/*.csv`) |
| J5.5 | Binary cache effective | full rebuild of the reference set from the local cache < 1 h, 0 packages recompiled (`emerge` output: no `>>> Compiling`) |
| J5.6 | Docs | README "Getting started" + `docs/` reviewed; every command quoted in them was run |

### Buffer (W13)

The buffer is reserved for slips. If it is unused, the work goes into
hardening the tests.

**Private release candidate.** No publication without explicit approval.

---

## 3. Pilot batch

### 3.1 Test machine

| Field | Value |
|---|---|
| Host CPU | Intel Xeon @ 2.30 GHz, **no KVM**: the VM runs under TCG (emulation), so build times measured here are not representative |
| VM vCPU / RAM | 4 vCPU / 8 GB (7 GiB visible to the guest) |
| Disk | 60 GB qcow2, thin, `discard=unmap`; 59 GB root filesystem |
| Host OS of VM | Debian 13 (trixie), cloud image |
| LFS book version | 12.4 |
| Portage version | 3.0.84 (run uninstalled, bash 5.3) |

### 3.2 Results

**Package selection.** The 20 packages cover the range from small to very
large, so the extrapolation is not biased toward small ones. Classes: S
(small), M (medium), L (large).

**Columns.**

- **Time:** wall-clock build time.
- **Peak:** maximum additional disk space used while the package builds.
- **Inst.:** installed size (`qsize`).
- **Pkg:** size of the GPKG binpkg.
- Estimates are written as ranges; measured values replace the "—".

| # | Package | Class | Time *(est.)* | Time (measured) | Peak *(est.)* | Peak (measured) | Inst. (measured) | Pkg (measured) |
|---|---|---|---|---|---|---|---|---|
| 1 | sys-libs/zlib | S | < 1 min | — | < 50 MB | — | — | — |
| 2 | app-arch/xz-utils | S | 1–2 min | — | < 100 MB | — | — | — |
| 3 | app-arch/zstd | S | 1–3 min | — | < 100 MB | — | — | — |
| 4 | app-arch/bzip2 | S | < 1 min | — | < 50 MB | — | — | — |
| 5 | sys-libs/ncurses | S | 2–4 min | — | < 200 MB | — | — | — |
| 6 | sys-libs/readline | S | < 1 min | — | < 50 MB | — | — | — |
| 7 | sys-apps/sed | S | 1–2 min | — | < 100 MB | — | — | — |
| 8 | sys-apps/grep | S | 1–2 min | — | < 100 MB | — | — | — |
| 9 | app-shells/bash | M | 2–4 min | — | < 200 MB | — | — | — |
| 10 | sys-apps/coreutils | M | 3–6 min | — | < 400 MB | — | — | — |
| 11 | dev-build/make | S | 1–2 min | — | < 100 MB | — | — | — |
| 12 | sys-apps/util-linux | M | 4–8 min | — | < 500 MB | — | — | — |
| 13 | dev-libs/openssl | M | 5–10 min | — | < 600 MB | — | — | — |
| 14 | dev-lang/perl | M | 5–10 min | — | < 600 MB | — | — | — |
| 15 | dev-lang/python | M | 8–15 min | — | < 1 GB | — | — | — |
| 16 | sys-libs/glibc | L | 15–30 min | — | 1–2 GB | — | — | — |
| 17 | sys-devel/gcc | L | 60–120 min | — | 3–5 GB | — | — | — |
| 18 | llvm-core/llvm | L | 90–180 min | — | 3–6 GB | — | — | — |
| 19 | llvm-core/clang | L | 60–150 min | — | 3–6 GB | — | — | — |
| 20 | sys-kernel/vanilla-kernel | L | 40–90 min | — | 2–4 GB | — | — | — |
| | **Total / max** | | **≈ 5–10 h** | — | **max ≈ 6 GB** | — | — | — |

**Footprint measured after the pilot.**

| Item | Estimate | Measured |
|---|---|---|
| Guest `df` used, end of pilot | ≈ 25 GB | — |
| Guest `df` used, peak during pilot | ≈ 31 GB | — |
| qcow2 "disk size" on host, peak | ≈ 33 GB | — |
| ccache size | ≤ 5 GB | — |
| Source archives for the pilot | ≈ 1 GB | — |

### 3.3 Extrapolation method (filled at W4)

The reference set (§4) is split into the same three classes, S, M and L,
plus the individually measured L packages.

```
time_total  = Σ_L measured_time(p)
            + n_M(ref) × mean_time(M, pilot)
            + n_S(ref) × mean_time(S, pilot)

peak_total  = baseline (OS + stage3 + distfiles + ccache + binpkgs + ISO work + swap)
            + max_L measured_peak(p)        # builds are sequential: only the largest peak counts
```

| Value | Estimate | Extrapolated (W4) | Measured (J5) |
|---|---|---|---|
| Reference-set build time, 4 vCPU | 12–25 h | — | — |
| Reference-set build time, 2 vCPU | 22–45 h | — | — |
| Peak disk (guest) | ≈ 43 GB | — | — |
| Margin under 60 GB | ≈ 28 % | — | — |
| Decision (go / reduction applied) | — | — | — |

### 3.4 Reproducibility indicator (filled at J2)

| Value | Measured |
|---|---|
| Pilot packages bit-identical over two builds | — / 20 |
| Main causes of difference | — |

---

## 4. Reference set (provisional)

**Counting rule (revised 2026-12-18, see §4.1).** The 50–100 bound counts
the **named reference packages**: the atoms of `@system` plus the extra
reference atoms. Dependencies pulled in automatically are measured and
reported (§4.1) but are not bounded by 50–100: the first measurement showed
that the base system alone has more than 100 compiled runtime packages.
What bounds the dependencies is the 54 GB disk gate (J1.5) and the build
time measured on the pilot batch.

The exact list is fixed at J2 by `emerge -pe @yoicore-reference`. If that
count exceeds 100, the reductions in §5 apply, in their stated order. The
groups below give the intent and a rough count.

| Group | Examples | ≈ count |
|---|---|---|
| Toolchain | binutils, gcc, glibc, linux-headers, llvm, clang, lld, compiler-rt | 8 |
| Core userland | baselayout (yoicore), coreutils, util-linux, findutils, grep, sed, gawk, diffutils, file, less, procps, psmisc, shadow, kmod, attr, acl, libcap, pam, libxcrypt | 19 |
| Shell and libraries | bash, ncurses, readline, zlib, xz-utils, zstd, bzip2, gzip, tar, cpio, openssl, libffi, expat, gmp, mpfr, mpc, libxml2 | 17 |
| Build tools | make, autoconf, automake, libtool, m4, bison, flex, gettext, patch, pkgconf, meson, ninja/samurai, cmake, perl, python | 15 |
| Init and boot | openrc, sysvinit, systemd-utils (udev), grub, efibootmgr, vanilla-kernel, dracut, installkernel | 8 |
| Filesystems | e2fsprogs, btrfs-progs, dosfstools | 3 |
| Package management | portage, sandbox, gentoolkit, portage-utils, ccache, cpuid2cpuflags, rsync | 7 |
| Signing | gnupg, libgcrypt, libgpg-error, libassuan, libksba, npth, gemato, openpgp-keys-yoicore | 8 |
| System and network | sudo, ca-certificates, dhcpcd, iproute2, openssh, nano | 6 |
| Installer and ISO | dialog, squashfs-tools, libisoburn (xorriso), mtools | 4 |
| `yoi` | app-admin/yoi | 1 |
| **Total** | | **≈ 96** |

**Note.** Python and Perl modules pulled in as dependencies may push the
real count above 100. The first lever is `USE` defaults in the profile that
avoid optional dependencies. The cuts in §5 come next.

### 4.1 Measured closure of `@system` (2026-12-18)

Measured with the real Portage (3.0.84 git) on ::yoicore, without a build:
`tools/close_deps.py --list` (the whole resolved graph of
`emerge --pretend --emptytree @system`), then `tools/runtime_closure.py --graph`.
Re-measured the same day: the first figures came from the merge list emerge
prints, which stops at the first build-time cycle (xz-utils <-> elt-patches,
broken by stage0), so bash, ncurses, readline, baselayout and about 90 other
packages were missing from them. "Counted" excludes `virtual/*`, `acct-*`,
`perl-core/*`, `app-alternatives/*` and `sec-keys/*` (no code of their own).
Lists: `docs/data/system-build-list.txt`, `docs/data/system-runtime-closure.txt`.

| Measure | Before trimming | After trimming |
|---|---|---|
| `@system` atoms (named) | 88 | 77 |
| Build list, all packages (`-pe @system`) | 290 (cut at a cycle) | 322 |
| Build list, counted | — | 250 |
| Runtime closure, all packages | 225 (cut at a cycle) | 201 |
| Runtime closure, counted | 169 (cut at a cycle) | **147** |
| Source downloads (cut list: lower bound) | 867 MB | 807 MB |

Trimming (both are profile changes, recorded in architecture §16, C21–C22):

1. LFS chapter 8 packages that only build or test other packages left
   `@system`: expect, gperf, intltool, XML-Parser, flit-core, packaging,
   wheel, setuptools, markupsafe, jinja2; and vim (nano is the editor).
   Portage still builds them when an ebuild needs them at build time.
2. `package.use` turns off optional runtime dependencies that a console base
   does not need: debuginfod (elfutils, binutils), device-mapper (grub),
   iptables (iproute2), ssl (gnupg's dirmngr), qmanifest (portage-utils),
   passwdqc (pambase), sendmail (sudo), netifrc (openrc).

Consequence for the reference set: with the extras of the table above
(LLVM ×4, kernel, dracut, ISO tools, openssh, cmake, btrfs-progs, …) the
runtime closure is **187 counted packages** and the build list **365**
(re-measured on the whole graph; the first estimate, 120 and 190, came from
the cut list). That is above the former "dependencies included" reading of
the 50–100 bound, hence the revised counting rule. The disk estimate of
architecture §13.2 assumed about 200 builds; the items that grow with the
number of builds are source archives (3 GB) and binpkgs (2 GB): even doubled,
the total stays near 48 GB, under the 54 GB gate *(est.)*, until the pilot
batch measures real sizes (J1.5). The "Source downloads" rows of both tables were
read from the cut list: they are lower bounds.

**Reference set `@yoicore-reference` (measured the same day).** The set file
is `repo/yoicore/sets/yoicore-reference` (`@system` + 20 named atoms).

| Measure | `@system` | `@yoicore-reference` |
|---|---|---|
| Named atoms | 77 | 97 |
| Build list, all / counted | 322 / 250 | 365 / 288 |
| Runtime closure, all / counted | 201 / 147 | 247 / **187** |
| Source downloads (cut list: lower bound) | 807 MB | 1 041 MB |

Choices made while closing it: `sys-kernel/vanilla-kernel` 6.18.68 (LTS
branch; Gentoo keeps every vanilla-kernel in `~amd64`, so this is the one
"testing" import), and `sys-fs/btrfs-progs -man` (Sphinx toolchain).
Lists: `docs/data/reference-build-list.txt`,
`docs/data/reference-runtime-closure.txt`.

Not yet measured: the effect of `package.provided` (stage0 tools) on the
build list.

### 4.2 Package sets beyond the reference set (2026-12-18)

Thematic sets in `repo/yoicore/sets/` (architecture C43). "Resolved" is the
number of packages in `emerge --pretend --emptytree @set` from an empty
system (`@system` included, 325 packages), measured with `tools/close_deps.py`
on the whole resolved graph (no import needed). Counts made before 2026-12-18
23:30 UTC read the merge list emerge prints, which stops at the first
build-time cycle broken by stage0, and some sets could not be counted alone
(pam <-> elogind cycle, C44): all rows were re-measured then.

| Set | Named atoms | Resolved | Content |
|---|---:|---:|---|
| `@yoicore-reference` | 21 | 364 | §4 |
| `@yoicore-desktop` | 3 | 618 | `@yoicore-advina` (default desktop since 2026-12-19), `@yoicore-hardware` (firmware, NVIDIA/AMD/Intel drivers, C53) and `firefox-bin` (C37, C39) |
| `@yoicore-cosmic` | 1 | 607 | COSMIC 1.12 (`cosmic-base/cosmic-meta`), the previous default, kept as an alternative |
| `@yoicore-cli` | 23 | 442 | shells, editors (vim, neovim), git, tmux, htop/btop, fastfetch, ripgrep, fd, bat, fzf, jq, nmap… |
| `@yoicore-apps` | 12 | 543 | thunderbird-bin, keepassxc, transmission, evince, gedit, file-roller, calculator, system monitor, dino, spell checking (en, fr) |
| `@yoicore-net` | 27 | 524 | NetworkManager, wpa_supplicant, bluez, cups, fwupd, cryptsetup, filesystems, VPN, nftables, chrony… |
| `@yoicore-dev` | 18 | 332 | cmake, meson, ninja, go, gdb, strace, valgrind, pip, git-lfs, ccache, sqlite… |
| `@yoicore-fonts` | 11 | 298 | Noto (+ emoji, CJK), DejaVu, Liberation, Fira, JetBrains Mono, Source Code Pro, Cantarell, Hack |
| `@yoicore-admin` | 14 | 338 | podman, distrobox, restic, rclone, syncthing, cronie, logrotate, doas, tcpdump, mtr, dig, inxi… |
| `@yoicore-media` | 8 | 462 | mpv, imv, yt-dlp, pavucontrol, ffmpegthumbnailer, imagemagick, playerctl, sox |
| `@yoicore-gfx` | 13 | 559 | gimp, darktable, eog, gthumb, simple-scan, gparted, baobab, gucharmap, xournalpp, flameshot, gnome-clocks, xdg-utils, inkscape |
| `@yoicore-cli-extra` | 21 | 357 | starship, atuin, eza, lsd, procs, bottom, git-delta, helix, ranger, nnn, mc, taskwarrior, aria2, httpie, age, pass, parallel, pv, ag, pigz, whois |
| `@yoicore-office` | 15 | 526 | gnumeric, abiword, homebank, zathura (+ PDF), newsboat, taskwarrior, GNOME Sudoku/Mines/2048/Chess, gnuchess, cowsay, fortune, pdfarranger |
| `@yoicore-av` | 13 | 558 | audacity, obs-studio, handbrake, celluloid, rhythmbox, cmus, mpd + ncmpcpp, cava, mediainfo, lame, opus-tools, flac |
| `@yoicore-sec` | 15 | 522 | wireshark (Qt6), firejail, clamav, fail2ban, tor + torsocks, sslscan, testssl, minisign, arp-scan, nethogs, iftop, netcat, yubikey-manager, tpm2-tools |
| `@yoicore-lang` | 18 | 413 | nasm, yasm, tcl/tk, swig, vala, gnuplot, ipython, black, pytest, mypy, postgresql, valkey, ocaml, erlang, nim, php (CLI), R (headless) |
| `@yoicore-hw` | 18 | 327 | lm-sensors, powertop, acpi, cpupower, ddcutil, i2c-tools, ethtool, testdisk, ddrescue, f2fs-tools, hwloc, mdadm, lvm2, fio, flashrom, gptfdisk, parted, irqbalance |
| `@yoicore-inet` | 19 | 468 | remmina (RDP, VNC, SSH), filezilla, qbittorrent, weechat, irssi, neomutt, msmtp, isync, lynx, w3m, profanity, lftp, iperf3, speedtest-cli, socat, mosh, sshfs, nfs-utils, wol |
| `@yoicore-games` | 19 | 472 | stone-soup (DCSS), seven-kingdoms, stockfish, gnugo, dosbox, mednafen, GNOME games (mahjongg, iagno, four-in-a-row, tali, nibbles, robots, quadrapassel, lightsoff, swell-foop, klotski, hitori, five-or-more), nyancat |
| `@yoicore-devtools` | 18 | 499 | meld, tig, ghex, ctags, cscope, cppcheck, doxygen, graphviz, bear, gperf, re2c, quilt, asciidoc, sphinx, editorconfig, mercurial, lldb 22, hyperfine |
| `@yoicore-sci` | 13 | 461 | qalculate-gtk, pari, pandas, sympy, aspell (en, fr), mupdf, qpdf, pdfgrep, pandoc-bin, discount, cmark, matplotlib |
| `@yoicore-wl` | 16 | 472 | wl-clipboard, grim, slurp, swappy, mako, wofi, waypipe, gnome-console, ydotool, gammastep, papirus and adwaita icons, adw-gtk3, espeak-ng, speech-dispatcher, orca (no braille) |
| `@yoicore-fonts-extra` | 20 | 308 | IBM Plex, Roboto, Ubuntu, Terminus, Inconsolata, Comic Neue, Carlito, Caladea, Symbols Nerd Font, Cascadia Code, Source Sans/Serif, Libertine, Gentium, Unifont, STIX, FreeFont, Font Awesome, Open Sans, URW |
| `@yoicore-print` | 17 | 507 | hplip (minimal, no binary plugin), gutenprint, foomatic-db + engine, splix, brlaser, cups-pdf, cups-browsed, cups-bjnp, epson-escpr, system-config-printer, sane-airscan, a2ps, enscript, tesseract + tessdata_fast, unpaper |
| `@yoicore-studio` | 17 | 554 | foot, dconf-editor, stress-ng, ardour, hydrogen, qjackctl (PipeWire `jack-sdk`), qsynth + fluidsynth, rosegarden, mixxx, easytag, picard, soundconverter, calf, x42-plugins, sonic-visualiser, kid3 |
| `@yoicore-virt` | 11 | 336 | docker + docker-cli + docker-compose, containerd, buildah, skopeo, podman-compose, slirp4netns, cri-tools, kubectl, virt-what (VMs: `@yoicore-vm`) |
| `@yoicore-python` | 37 | 452 | requests, httpx, flask, django, uvicorn, aiohttp, websockets, beautifulsoup4, lxml, pyyaml, openpyxl, rich, click, typer, tqdm, pydantic, sqlalchemy, alembic, psycopg 3, redis, paramiko, pyserial, psutil, watchdog, build, twine, poetry, tox, flake8, pylint, isort, coverage… |
| `@yoicore-gtkapps` | 19 | 548 | gnome-text-editor, mousepad, geany + plugins, thunar, nemo, ristretto, gnote, galculator, catfish, solaar, gnome-font-viewer, xfce4-terminal, xfce4-taskmanager, xarchiver, geeqie, gpicview, gnome-screenshot, blueman |
| `@yoicore-vm` | 7 | 483 | qemu 11.1.4 (x86_64 softmmu only; `~amd64` upstream, C45), libvirt (OpenRC; swtpm dependency removed, vTPM not available), virt-manager, virt-viewer, edk2-bin (UEFI), seabios-bin, virtiofsd |
| `@yoicore-qtapps` | 10 | 496 | featherpad, qterminal, qpdfview, nomacs, photoqt, qalculate-qt, qmmp, smplayer, qt6ct, vlc 3.0.24 (pinned: Gentoo's stable vlc 4 snapshot needs KDE Frameworks) |
| `@yoicore-server` | 18 | 453 | nginx, apache, lighttpd, caddy, postfix, dovecot, unbound, haproxy, squid, vsftpd, mosquitto, minidlna, memcached, radvd, openntpd, monit, prometheus, node_exporter |
| `@yoicore-cli3` | 33 | 472 | github-cli, moreutils, rlwrap, entr, broot, dust, miller, units, qrencode, zbar, figlet, toilet, cmatrix, asciinema, rsnapshot, rdfind, fdupes, jdupes, renameutils, mmv, trash-cli, nload, vnstat, bmon, glances, sysstat, atop, progress, cpulimit, tmate, byobu, ttyd, dstat |
| `@yoicore-emu` | 15 | 520 | mgba, melonds, pcsx2, fbzx, mednaffe, vice, simh, punes, free42, x48, uade, spectemu, qtrvsim, hercules-sdl, nemu (qemu frontend) |
| `@yoicore-backup` | 27 | 330 | rdiff-backup, dar, burp, fsarchiver, snapper, lsyncd, safecopy, extundelete, ext4magic, foremost, par2cmdline, zpaq, lrzip, lzip, plzip, pbzip2, lzop, ncompress, atool, arj, innoextract, cdrtools, dvd+rw-tools, bchunk, ccd2iso, cdrdao, squashfuse |
| `@yoicore-comm` | 23 | 579 | mutt, alpine, claws-mail, notmuch, fetchmail, getmail, mailutils, procmail, bogofilter, maildrop, abook, khard, calcurse, remind, when, pidgin, mumble, ii, elinks, links, tin, slrn, rtorrent |
| `@yoicore-edu` | 18 | 556 | tuxpaint (+ stamps), gtypist, klavaro, stellarium, xplanet, xephem, maxima + wxmaxima, octave, iverilog, gtkwave, ngspice, xcircuit, minicom, picocom, avrdude, openocd |
| `@yoicore-docs` | 30 | 475 | txt2tags, lowdown, mandoc, man-pages, psutils, xmlto, antiword, wv, unrtf, docx2txt, html-xml-utils, htmltidy, diction, recode, highlight, source-highlight, xpdf, html2text, zathura plugins (mupdf, cb, ps, djvu), dictd + WordNet and V.E.R.A. dictionaries, sdcv, wordnet, mythes, hyphen, translate-shell |
| `@yoicore-i18n` | 28 | 460 | fcitx5 (+ gtk, qt, configtool, anthy, chinese-addons, hangul, m17n, rime), librime, anthy, unicode-emoji, unicode-data, hunspell and aspell dictionaries for de, es, it, pt, nl, pl, ru, sv |
| `@yoicore-tex` | 6 | 626 | TeX Live 2024 (`app-text/texlive`: extra, graphics, LuaTeX, XeTeX, MetaPost, science, dvipng, English and French collections), latexmk, biber, TeXstudio, LyX, Gummi |
| `@yoicore-lang2` | 23 | 543 | sbcl, clisp, ecl, gcl, guile, chicken, racket, mit-scheme, gauche, tinyscheme, fpc + lazarus, crystal, luajit, fennel, jimtcl, squirrel, swi-prolog, gprolog, tcc, byacc, perltidy, perlcritic |
| `@yoicore-cad` | 13 | 630 | openscad, librecad, solvespace, povray, wings, gerbv, assimp, opencollada, trimesh, pycollada, cgcode, vtk, freecad |
| `@yoicore-db` | 18 | 469 | mariadb + connector-c, pgbouncer, pgcli, litecli, sqlitebrowser, unixODBC, etcd, sqlcipher, pspg, mydumper, kyotocabinet, tokyocabinet, leveldb, rocksdb, xapian, rrdtool, mdbtools |
| `@yoicore-mobile` | 16 | 393 | android-tools + udev rules, heimdall, libmtp, simple-mtpfs, libimobiledevice, ifuse, usbmuxd, libgphoto2, gphoto2, modemmanager, usb_modeswitch, gammu, ebook-tools, gpodder, f3 |
| `@yoicore-boot` | 19 | 348 | syslinux, memtest86+, mokutil, sbctl, sbsigntools, tpm2-tss, fscrypt, nilfs-utils, jfsutils, dmraid, thin-provisioning-tools, sdparm, sg3_utils, ms-sys, hwinfo, kexec-tools, zram-init, earlyoom, udisks |
| `@yoicore-a11y` | 23 | 516 | brltty, espeakup, yasr, flite, sphinx2, liblouis, nfbtrans, accerciser, caribou, mousetweaks, xmag, xdotool, xbindkeys, sxhkd, screenkey, xkeycaps, xkbutils, xmodmap, xev, evtest, xautomation, unclutter-xfixes, xsel |
| `@yoicore-radio` | 29 | 544 | hamlib, rtl-sdr, soapysdr (+ rtlsdr, hackrf modules), hackrf-tools, airspy, fldigi, flrig, flamp, flmsg, xastir, qsstv, xlog, tlf, gpredict, xdx, unixcw, cwdaemon, grig, ax25-tools, ax25-apps, libax25, tucnak, kochmorse, qrq, dxcc, ibp, adifmerg |
| `@yoicore-gis` | 26 | 584 | proj, geos, gdal, libgeotiff, shapelib, libspatialindex, pdal, spatialite, freexl, librttopo, laszip, gpsd, gpsbabel, gpxsee, routino, osmctools, geocode-glib, xtide, gmt, grass, gtk-g-rays2, libshumate, geoclue, pyproj, shapely, rtree |
| `@yoicore-term` | 35 | 509 | alacritty, kitty, xterm, rxvt-unicode, st, terminator, sakura, ptyxis, tilda, zutty, mlterm, guake, dvtm, dtach, reptyr, lnav, vifm, neofetch, hyfetch, screenfetch, ttyrec, sl, hstr, tcsh, mksh, dash, yash, zsh-completions, zsh-syntax-highlighting, nushell, ksh, loksh, autojump, powerline, bash-completion |
| `@yoicore-photo` | 32 | 548 | rawtherapee, libraw, dcraw, hugin, enblend, autopano-sift-C, exiv2, exif, exiftool, jhead, gphotofs, argyllcms, fotocx, converseen, lximage-qt, viewnior, feh, sxiv, pqiv, fbida, jpegoptim, jpeginfo, jpegpixi, recoverjpeg, aaphoto, optipng, pngquant, pngcheck, oxipng, gifsicle, zopfli, libjxl |
| `@yoicore-elec` | 24 | 617 | kicad 9 (+ symbols, footprints, templates), gnucap, gspiceui, xoscope, nvc, xnec2c, systemc, espresso-ab, esptool, platformio, sdcc, gputils, dfu-programmer, picotool, gpsim, avra, urjtag, gnusim8085, dfu-util, cutecom, moserial |
| `@yoicore-perl` | 71 | 669 | DBI and drivers, Moose, Moo, Type-Tiny, JSON/YAML, libwww-perl, Mojolicious, Plack, Template-Toolkit, DateTime, Path-Tiny, Log-Log4perl, XML-LibXML, Net-OpenSSH, perl-ldap, Email-Sender, Test-Most, Devel-NYTProf, Devel-Cover, App-cpanminus, App-perlbrew, ack, … |
| `@yoicore-advina` | 36 | 558 | advina (the maintainer's own desktop, built unpatched from commit da10573) and every program it calls: xwayland, greetd, pipewire, wireplumber, libpulse (pactl), networkmanager, bluez, playerctl, power-profiles-daemon, brightnessctl, cliphist, wl-clipboard, foot, fastfetch, xdg-utils, xdg-user-dirs, adwaita-icon-theme, Outfit font, xdg-desktop-portal-gtk/-wlr, wf-recorder, libnotify, polkit, gnome-keyring, gsettings-desktop-schemas, sudo, dbus, pciutils, procps, git, ufw, curl, flatpak, grim, slurp |
| `@yoicore-devops` | 25 | 539 | perf, iotop, sysprof, rr, nodejs, just, yq, zoxide, duf, difftastic, ansible, redis, tailscale, helm, opentofu, bandwhich, trippy, doggo, pre-commit, uv, ruff, gopls, delve, gopass |
| `@yoicore-wm` | 42 | 623 | sway (+ swaybg, swayidle, swaylock, waybar, kanshi), labwc, wayfire, Xorg + i3, bspwm, openbox, herbstluftwm, fluxbox, awesome, qtile, polybar, rofi, dunst, picom, lightdm, conky… |
| `@yoicore-gnomeapps` | 12 | 619 | nautilus, loupe, papers, gnome-calendar, gnome-firmware, gnome-terminal, seahorse, gnome-music, lollypop, totem, brasero |
| `@yoicore-kdeapps` | 19 | 644 | dolphin, konsole, kate, okular, gwenview, ark, kcalc, filelight, kolourpaint, kdiff3, spectacle, partitionmanager, haruna, ktorrent, k3b |
| `@yoicore-science` | 34 | 671 | GAP, Singular, Coq, glpk, nauty, gmp-ecm, flint, OpenBLAS, GSL, FFTW, HDF5, cfitsio, scikit-learn, statsmodels, seaborn, xarray, h5py, PyTables, networkx, Jupyter Notebook + ipykernel, wcslib, samtools, mafft, muscle, clustal-omega, Open Babel (no InChI), GROMACS, Gwyddion, Grace, wcalc, bc-gh, h5utils, LAMMPS |
| `@yoicore-audio` | 32 | 578 | MuseScore 4, Qtractor, Yoshimi, Guitarix, amsynth, Aeolus, Helm, seq24, SooperLooper, Qsampler + LinuxSampler + gigedit, QMidiArp, MilkyTracker, Schism Tracker, Patchage, jalv, jack_capture, jaaa, QasTools, jack-keyboard, TiMidity++ (freepats), ChucK, Audacious, abcde, mp3splt-gtk, swh/tap/caps/mda/zam plugins, noise-repellent |
| `@yoicore-security` | 30 | 533 | John the Ripper, hashcat, aircrack-ng, Lynis, chkrootkit, AIDE, magicrescue, YARA-X, binwalk, rizin + Cutter, flawfinder, bandit, hydra, ettercap, hping, ZMap, p0f, arpwatch, macchanger, Yersinia, Scapy, proxychains, md5deep, ssdeep, chntpw, audit, oath-toolkit, sshguard, pwgen |
| `@yoicore-games-extra` | 20 | 546 | SuperTuxKart, OpenTTD (+ OpenGFX, OpenSFX, OpenMSX), Xonotic, SuperTux, Warzone 2100, Neverball, Armagetron Advanced, FreeOrion, Simon Tatham's puzzles, GNU Backgammon, XBoard, ScummVM, Chocolate Doom, Pingus, Teeworlds, Micropolis, PyChess, FreedroidRPG, Freeciv, LGeneral; all but Freeciv `~amd64` upstream (C45) |
| `@yoicore-writing` | 35 | 604 | FocusWriter, ReText, GNU Emacs, JED, JOE, mg, Zile, vis, Kakoune, micro, ne, Leafpad, TEA, Bluefish, SciTE, CherryTree, FeatherNotes, hnb, tdl, CoolReader (crqt-ng), xCHM, NFO Viewer, Aiksaurus, Nuspell, Verbiste, GNOME Dictionary, wdiff, codespell, mdBook, cmark-gfm, HTMLDOC, XMLStarlet, odt2txt, Ocrad, Scribus |
| `@yoicore-sysmon` | 35 | 519 | NVTOP, nmon, bpytop, below, GKrellM, ps_mem, xsensors, GSmartControl, hw-probe, cpuid, CPU-X, msr-tools, radeontop, amdgpu_top, mesa-progs, vulkan-tools, powerstat, acpitool, QDirStat, duc, agedu, iptraf-ng, ifstat, bwm-ng, jnettop, pktstat, memtester, i7z, stress, sysbench, bonnie++, dbench, ioping, wrk, netperf |
| `@yoicore-net-extra` | 31 | 585 | Axel, Wget2, gallery-dl, Streamlink, transmission-remote-gtk, Nicotine+, mktorrent, megatools, Unison, zsync, davfs2, cadaver, NcFTP, tnftp, gFTP, ZoiteChat, poezio, Toxic, sfeed, aerc, s-nail, autossh, PuTTY, keychain, rdesktop, OpenConnect, vpnc, openfortivpn, NetworkManager OpenVPN/vpnc plugins, httping |
| `@yoicore-astro` | 26 | 638 | Celestia, KStars (+ INDI, StellarSolver), libnova, SER Player, PyEphem, ERFA, PAL, Gnuastro, SExtractor (no model fitting), SWarp, MissFITS, STIFF, SkyMaker, WeightWatcher, Stuff, WCSTools, Funtools, Montage, fitspng, FITSH, xfitsview, emcee, lmfit, fitsio; most `~amd64` upstream (C45) |
| `@yoicore-math` | 35 | 755 | Mathomatic, Genius, Yacas, GiNaC, gp2c, eclib, lcalc, SYMPOW, primesieve, primecount, Normaliz, 4ti2, Frobby, Gfan, PALP, planarity, calc, Euler, num-utils, ent, Z3, MiniSat, CaDiCaL, Kissat, lp_solve, HiGHS, Veusz, fityk, QuickPlot, g3data, ePiX, SpeedCrunch, pcalc, hexcalc, datamash |
| `@yoicore-retro` | 35 | 583 | MAME, higan, Nestopia, FCEUX, Stella, RMG, VBA-M, Atari800, openMSX, lxdream, Hatari + EmuTOS, ARAnyM, FS-UAE (+ launcher), Fuse (+ utils), xcpc, xtrs, DOSBox Staging (no SC-55), DOSEMU, 86Box, PCem, Bochs, GXemul, Plus42, Exult, Frotz, dMagnetic, fheroes2, Odamex (no odalaunch), ScummVM tools, uCON64, Eureka, DeuTex; all but DOSEMU and xtrs `~amd64` upstream (C45) |
| `@yoicore-files` | 33 | 561 | PCManFM, PCManFM-Qt, SpaceFM, Xfe, gentoo, GNOME Commander, Worker, Engrampa, patool, dtrx, cabextract, unshield, lbzip2, pixz, tarlz, archivemount, fuse-zip, AVFS, fuseiso, bindfs, mergerfs, gocryptfs, udiskie, duperemove, hardlink, Recoll, plocate, ugrep, rename, detox, convmv, dfc, xdiskusage |
| `@yoicore-shell` | 33 | 405 | rc, sash, posh, Heirloom sh, GNU Rush, pdmenu, kshdb, Bats, Liquid Prompt, McFly, thefuck, Bashish, WCD, skim, peco, pet, abduco, Zellij, most, grc, MultiTail, colordiff, jo, fx, dasel, csvkit, ripgrep-all, dateutils, vit, khal, boxes, banner, screenie |
| `@yoicore-music` | 33 | 615 | Strawberry, Quod Libet, DeaDBeeF, XMMS2, Goggles Music Manager, Musique, mpg123, MikMod, Ario, Sonata, Quimup, Xfmpc, ncmpc, vimpc, mpc, mpdscribble, mpdas, cmusfm, upmpdcli, Snapcast, Streamripper, beets, puddletag, id3ed, mp3info, MP3Gain, VorbisGain, WaveGain, MP3val, Asunder, shntool, Monkey's Audio, split2flac |
| `@yoicore-video-extra` | 29 | 646 | Avidemux, GPAC, AtomicParsley, MJPEG Tools, x264, x265, rav1e, SMPlayer, QMPlay2, Parole, Bino, Gaupol, Subtitle Editor, subliminal, DVDAuthor, dvdbackup, vobcopy, lsdvd, VCDImager, DevedeNG, SimpleScreenRecorder, recordMyDesktop, guvcview, Webcamoid, Motion, dvgrab, untrunc, yle-dl, libva-utils |
| `@yoicore-bio` | 33 | 518 | BWA, BCFtools (1.23.1, for htslib 1.23), bedtools, VCFtools, BamTools, pysam, kallisto, Velvet, HMMER, Infernal, EMBOSS (no PROSITE/REBASE data), Exonerate, ClustalW, T-Coffee, Kalign, ProbCons, MUMmer, CD-HIT, FastTree, RAxML, PhyML, MrBayes, PAML, PHYLIP, TREE-PUZZLE, Newick Utilities, TreeView X, SeaView, Prodigal, GlimmerHMM, Primer3, PLINK, mothur; most `~amd64` upstream (C45) |
| `@yoicore-chem` | 28 | 625 | Molsketch, Chemtool, EasyChem, GNOME Chemistry Utils, wxMacMolPlt, GPeriodic, gElemental, elem, BODR, chemical-mime-data, AutoDock Vina, AutoDock, DSSP, ksdssp, PROPKA, MDTraj, ParmEd, Moldy, MPQC, PSI, MUSTANG, TM-align, THESEUS, Raster3D, ChemEx, Libint, Libxc, spglib; most `~amd64` upstream (C45) |
| `@yoicore-lang3` | 34 | 552 | Elixir 1.20 (for Erlang 29), LFE, Gforth, Gambit, STklos, Chez Scheme, Bigloo, Clozure CL, Poly/ML, MLton, SML/NJ, Janet, Regina REXX, Icon, GnuCOBOL, Algol 68 Genie, f2c, Qore, ISLisp, Maude, Nelua, MoarVM + Rakudo, Luau, Tcllib, Tklib, tkcon, Itcl, BWidget, Jsonnet, Hare, pcc, MicroPython, TypeScript; most `~amd64` upstream (C45) |
| `@yoicore-dev-libs` | 35 | 358 | Boost, fmt, spdlog, Catch2, GoogleTest, Google Benchmark, doctest, Criterion, cmocka, CppUnit, nlohmann/json, Abseil, range-v3, CLI11, GSL, Eigen, toml++, FlatBuffers, gRPC, WebSocket++, cereal, magic_enum, argparse, RE2, Vectorscan, expected-lite, parallel-hashmap, sol2, Glaze, LibTomCrypt, libcbor, AsmJit, libpqxx (7.10.7, for Python 3.14), hiredis, Armadillo |
| `@yoicore-container` | 33 | 460 | crun, runc, conmon, Netavark, Aardvark DNS, passt, fuse-overlayfs, bubblewrap, catatonit, LXCFS, Apptainer (setuid starter), umoci, dive, nerdctl, CNI plugins, podman-tui, Docker Buildx, docker-credential-helpers (Secret Service), CRI-O, k3d, k9s, minikube, kubeseal, kubelogin, Flux, cosign, Syft, Grype, PRoot, fakechroot, fakeroot, schroot, debootstrap |
| `@yoicore-mail` | 29 | 677 | mu, mairix, mpop, fdm, mswatch, rss2email, b4, swaks, ripmime, tnef, grepmail, MHonArc, imapfilter, sieve-connect, SpamAssassin, Rspamd, SpamProbe, Pyzor, Razor, OpenDKIM, OpenDMARC, Postgrey, SQLgrey, policyd-weight, libspf2, milter-regex, rblcheck, mailfilter, IMAPClient |
| `@yoicore-crypto` | 33 | 688 | ccrypt, scrypt, aespipe, mcrypt, CryFS, srm, ssss, paperkey, pgpdump, GPA, signing-party, Sequoia (sq, sqv, sop, chameleon-gnupg), signify, md6sum, QtPass, pass-otp, pass-update, kpcli, Password Safe, Gorilla, XCA, Easy-RSA, CFSSL, Certbot, dehydrated, acme-tiny, mkp224o, stoken, ykpers, crackpkcs12 |
| `@yoicore-data` | 29 | 640 | DuckDB, Apache Arrow + pyarrow, Polars, TinyCDB, cdb, QDBM, GNU Recutils, rqlite, InfluxDB, jaq, jc, JMESPath, jsonpath-ng, ijson, cbor2, XlsxWriter, xlwt, odfpy, mysqlclient, mycli, pg_top, pg_activity, pgxnclient, Percona Toolkit, Plotly, Pygal, XD3D, GLE; many `~amd64` upstream (C45) |
| `@yoicore-web-dev` | 30 | 412 | Hugo, esbuild, SassC, tree-sitter CLI, livereload, html5-parser, Read the Docs and Furo Sphinx themes, MyST, HTTrack, urlwatch, Hurl, httpstat, websocat, Siege, hey, httpbin, Gunicorn, uWSGI (Python plugin), Tinyproxy, Privoxy, act, gitui, python-lsp-server + ruff plugin, Uncrustify, Artistic Style, checkbashisms, luacheck, inotify-tools |
| `@yoicore-fun` | 35 | 503 | xcowsay, ponysay, bsod, robotfindskitten, rfksay, kernelcookies and BOFH fortunes, tty-clock, XPenguins, xteddy, xfishtank, xdesktopwaves, xmountains, xdaliclock, xlockmore, XaoS, GtkLife, bsd-games, wumpus, typespeed, usolitaire, nudoku, bastet, freesweep, greedy, tint, ASCII Invaders, netris, nibbles, Cavez of Phear, NetHack, Angband, Moria, Phalanx, GNU Shogi; most `~amd64` upstream (C45) |
| `@yoicore-fonts-intl` | 35 | 423 | AR PL, WenQuanYi Zen Hei, bitmap and Unibit, Source Han Sans, LXGW WenKai, IPA, IPAex, VL Gothic, Takao, Koruri, M+ Outline, Sazanami, UmePlus, Nanum, Baekmuk, Un, Lohit (13 Indic scripts), Ekushey Bangla, LKLUG, Pothana2000, KACST, SIL Arabic, Farsi, Culmus, SIL Ezra, Thai, Khmer, Padauk, Abyssinica, Jomolhari, Tibetan Machine, ParaType, Galatia, Quivira |
| `@yoicore-x11-utils` | 36 | 391 | xeyes, xclock, oclock, xcalc, xload, xlogo, xconsole, xclipboard, xedit, xman, bitmap, editres, xfd, xlsfonts, xlsclients, xkill, xinput, setxkbmap, xgamma, xsetroot, xwd, xwud, xcursorgen, transset, wmctrl, numlockx, xprintidle, autocutsel, hsetroot, xwallpaper, slock, xtrlock, xvkbd, xcompmgr, x11vnc, maim |
| `@yoicore-gtk-extra` | 25 | 538 | Xfce4 Screenshooter, Parcellite, Xpad, Zim, xfce4-notifyd, Xfce Appfinder, xfce4-dict, Gigolo, Thunar archive plugin, Xfburn, gLabels, FontForge, Alacarte, cbatticon, PNMixer, Volume Icon, LXTask, LXInput, LXRandR, Zenity, gxmessage, gtkdialog, Xdialog, GNOME Disks, Glade |
| `@yoicore-docs-extra` | 30 | 670 | Advanced Bash-Scripting Guide, TLDP HOWTOs, Linux Kernel in a Nutshell, PMS, devmanual, BLAS and LAPACK man pages, Qt 6 docs, cppman, man pages in Japanese, Russian, Chinese and 9 European languages (man-pages-l10n), aha, ansifilter, dblatex, grip, xmldiff, rarian, gi-docgen, Breathe, numpydoc, restructuredtext-lint, doc8, six Sphinx extensions |
| `@yoicore-pentest` | 36 | 418 | masscan, Nikto, dnsenum, dnsmap, dnstracer, nbtscan, netdiscover, ike-scan, ssh-audit, dsniff, ngrep, sslsplit, ssldump, sngrep, tcpflow, tcpreplay, packit, fragroute, netsed, Sleuth Kit, AFFLIB, scalpel, YARA, unhide, radamsa, zzuf, honggfuzz, fcrackzip, pdfcrack, hashcat-utils, ophcrack, Reaver, mfoc, radare2, checksec, spectre-meltdown-checker; 21 `~amd64` upstream (C45) |
| `@yoicore-netsrv` | 35 | 515 | Knot DNS, PowerDNS Authoritative and Recursor, dnsdist, CoreDNS, dnscrypt-proxy, ddclient, Kea, ProFTPD, Pure-FTPd, tftp-hpa, Cyrus IMAP, mlmmj, OpenLDAP, ngIRCd, InspIRCd, ZNC, Ergo, soju, Prosody, Icecast, stunnel, lldpd, FRRouting, BIRD, Dropbear, strongSwan, ocserv, tinc, i2pd, Dante, sshuttle, Pound, Nagios Core, Monitoring Plugins |
| `@yoicore-backup-extra` | 35 | 504 | btrbk, Back In Time, duplicity, duply, dirvish, backupninja, backup-manager, ccollect, Relax-and-Recover, Bacula, Amanda, bees, compsize, btrfsmaintenance, dd_rescue, xfsdump, zerofree, dvdisaster, ISO Master, X-CD-Roast, cdw, clzip, lunzip, lziprecover, pdlzip, bzip3, pxz, wimlib, zchunk, AdvanceCOMP, makeself, cksfv, dump, mt-st, wipe |
| `@yoicore-games3` | 35 | 548 | Chromium B.S.U., BZFlag, Moon Buggy, XBlast, Barrage, AstroMenace, Powermanga, rRootage, Noiz2sa, LBreakout2, XGalaga, OpenTyrian, Ri-li, Jump'n'Bump, Blobby Volley, Pioneers, xmahjongg, Cute Chess, Atomix, Fish Fillets, Gweled, PipeWalker, Xye, Einstein, LTris, LPairs, Liquid War, Dune Legacy, MegaGlest, Trigger, DustRacing2D, Tux Math, Minetest, Crispy Doom, TinTin++; all `~amd64` upstream (C45) |
| `@yoicore-fonts-code` | 30 | 538 | Anonymous Pro, Fantasque Sans Mono, Iosevka, Hermit, Intel One Mono, JuliaMono, Monoid, Office Code Pro, ProggyFonts, Spleen, Termsyn, Go Mono, Inconsolata LGC, Dina, ohsnap, Glass TTY VT220, Powerline symbols, Droid, Bitstream Vera, MonteCarlo, jmk X11 fonts, Artwiz, Clear Sans, Courier Prime, B612, kterm, root-tail, yeahconsole, Terminology, WezTerm; 11 `~amd64` upstream (C45) |
| `@yoicore-pylibs` | 27 | 606 | pygame, notify2, pyinotify, simplejson, python-gnupg, scikit-image, imageio, PyAudio, soundfile, natsort, qrcode, pyzbar, pylast, musicbrainzngs, Qt Console, PyEnchant, pyspellchecker, MSS, QtAwesome, QtPy, pywayland, pulsectl, python-vlc, piexif, cssselect2, python-magic, pyfuse3; 5 `~amd64` upstream (C45) |
| `@yoicore-maps` | 25 | 548 | Merkaartor, Viking, FoxtrotGPS, osm2pgsql, GPX Viewer, gpscorrelate, readosm, GeographicLib, geopy, folium, rasterio, affine, pymap3d, xyzservices, s2geometry, tcd-utils, GSHHS and its data, mtkbabel, mc2bsbh, gmaptool, OwnTracks Recorder, OWSLib, geographiclib, OGDI; 20 `~amd64` upstream (C45) |
| `@yoicore-sdr` | 27 | 620 | GNU Radio, gr-osmosdr, gr-iqbal, gr-rds, gr-paint, gr-ieee802154, gr-scopy, Gqrx, gqrx-scanner, Inspectrum, SigDigger, rtl_433, Direwolf, CHIRP, xwxapt, UHD, SoapyUHD, bladeRF, SoapyBladeRF, SoapyPlutoSDR, LimeSuite, SoapyRemote, osmo-fl2k, horst, Ubertooth, crackle, AirTraf; 18 `~amd64` upstream (C45) |
| `@yoicore-perl-libs` | 34 | 596 | Gtk3, Glib-Object-Introspection, Tk, Curses, Curses-UI, PDF-API2, PDF-Builder, GD, GDGraph, Font-TTF, Image-Size, Image-Sane, MP3-Info, MP3-Tag, Mail-Sendmail, Net-XMPP, Net-Jabber, Net-IRC, POE, Net-SNMP, SNMP_Session, Net-Pcap, NetPacket, Net-SSH-Perl, Crypt-SSLeay, Authen-PAM, Math-GMP, Math-Pari, Sys-Statistics-Linux, Proc-Daemon, Spreadsheet-WriteExcel, Text-Markdown, File-MimeInfo, Archive-Tar-Wrapper |
| `@yoicore-laptop` | 35 | 503 | TLP, thermald, Laptop Mode Tools, powercap-utils, powermgmt-base, thinkfan, i8kutils, IBAM, hdapsd, rogauracore, intel-undervolt, throttled, RyzenAdj, acpilight, NUT, sispmctl, uhubctl, wluma, iasl, pmtools, autosuspend, uswsusp, EDAC utils, vbetool, hd-idle, ipmitool, ipmiutil, haveged, rng-tools, watchdog, bolt, fbset, input-utils, OpenRazer, SeaBIOS; 7 `~amd64` upstream (C45) |
| `@yoicore-codecs` | 35 | 495 | JasPer, libmng, libwmf, libicns, libopenraw, libfpx, LERC, libsixel, libyuv, libspng, NanoSVG, jbig2enc, DevIL, liblqr, Xvid, opencore-amr, vo-aacenc, vo-amrwbenc, OpenH264, libmpeg2, libdca, codec2, libvmaf, libxmp, libopenmpt, Game Music Emu, quirc, Zint, APNG Assembler, icoutils, ImageWorsener, jp2a, pdf2svg, img2pdf, Chafa; 1 `~amd64` upstream (C45) |
| `@yoicore-net-clients` | 35 | 589 | atftp, cmdftp, netkit ftp, yafc, ircII, irssi-xmpp, ScrollZ, senpai, sic, KVIrc, pisg, rsstail, Snownews, Surfraw, w3mmee, netrik, uGet, mailx, CenterIM, sendxmpp, Tkabber, suite3270, s3cmd, connect, wput, OpenRDAP, jwhois, bsdwhois, telnet-bsd, htpdate, Nextcloud client, wakeonlan, sipcalc, ipv6calc, sstp-client; 4 `~amd64` upstream (C45) |
| `@yoicore-spell` | 35 | 41 | Hunspell dictionaries for Afrikaans, Bulgarian, Catalan, Czech, Welsh, Danish, Greek, Esperanto, Estonian, Faroese, Irish, Galician, Hebrew, Croatian, Hungarian, Indonesian, Icelandic, Kazakh, Khmer, Kurdish, Lithuanian, Latvian, Maori, Macedonian, Malay, Norwegian (Bokmål, Nynorsk), Brazilian Portuguese, Romanian, Slovak, Slovenian, Albanian, Swahili, Turkish, Ukrainian |
| `@yoicore-lua-tcl` | 34 | 377 | busted, luassert, say, mediator_lua, lua-term, lua_cliargs, luasystem, busted-htest, LDoc, Penlight, compat53, cqueues, lanes, dkjson, luajson, LuaLDAP, Lutok, tolua++; BLT, Tix, TclX, TclXML, Thread, tclreadline, tclpython, mysqltcl, Snack, Tcl3D, Togl, tkdnd, Tktable, TkTreeCtrl, Visual Tcl, expect-lite |
| `@yoicore-text` | 33 | 445 | c2ps, u2ps, cedilla, paps, txt2pdbdoc, code2html, grutatxt, htmlinc, vilistextum, xlhtml, o3read, epstool, bibclean, bibutils, gv, lv, lesspipe, pinfo, an, asa, cwtext, hd2u, msort, rpl, unac, talkfilters, spellutils, barcode, sloccount, UUDeview, wgetpaste, ydpdict, libydpdict |
| `@yoicore-pylibs2` | 35 | 415 | markdown2, mistletoe, textile, Pyphen, phonenumbers, python-stdnum, humanfriendly, coloredlogs, PrettyTable, texttable, rich-argparse, cmd2, sh, Plumbum, DiskCache, PyOTP, PyKeePass, libarchive-c, pyzstd, bitarray, python-box, voluptuous, validators, tldextract, Faker, inflect, Wand, pytesseract, pydot, Mido, python-rtmidi, discid, paho-mqtt, tenacity, DeepDiff |
| `@yoicore-aspell` | 35 | 316 | Aspell dictionaries for Afrikaans, Arabic, Belarusian, Bulgarian, Catalan, Czech, Welsh, Danish, Greek, Esperanto, Estonian, Finnish, Faroese, Irish, Galician, Hebrew, Croatian, Hungarian, Indonesian, Icelandic, Kurdish, Lithuanian, Latvian, Maori, Macedonian, Malay, Norwegian (Bokmål, Nynorsk), Brazilian Portuguese, Romanian, Slovak, Slovenian, Swahili, Turkish, Ukrainian |
| `@yoicore-pylibs3` | 35 | 357 | intervaltree, toolz, munch, anyascii, textdistance, structlog, peewee, APSW, Whoosh, ldap3, pyroute2, jsonpickle, boltons, Cerberus, click-default-group, crcmod, croniter, lz4, msgspec, netifaces, polib, PyMongo, PySMI, PySNMP, python-ldap, aiofiles, freezegun, immutabledict, ordered-set, parse, parse_type, pyrsistent, retrying, time-machine, hiredis |
| `@yoicore-clibs` | 35 | 331 | cpptoml, ctemplate, curlpp, ExprTk, gulrak filesystem, jsoncons, msgpack-cxx, prometheus-cpp, tree.hh, valijson, cxxopts, immer, lager, zug, mimetic, sexpp, TinyXML, UnitTest++, UniValue, QR Code generator, libcsv, libxls, libxlsxwriter, libb64, libbase58, libslz, fstrm, iksemel, libmodbus, libtsm, Onigmo, QuickJS-ng, stb, TLSH, Cgreen |
| `@yoicore-tree-sitter` | 34 | 34 | Tree-sitter grammars for Bash, C#, C++, CMake, CSS, embedded templates, Gleam, Go, Haskell, HTML, Java, JavaScript, JSDoc, JSON, Julia, Markdown inline, OCaml, PHP, PHPDoc, Python, QL, regex, Ruby, Rust, Scala, queries (tsq), TSX, TypeScript, Clojure, Erlang, PowerShell, Racket, Unison, XML; 6 `~amd64` upstream (C45) |
| `@yoicore-x11-misc` | 35 | 476 | gmrun, j4-dmenu-desktop, dex, MenuMaker, iDesk, wbar, fbpanel, trayer-srg, peksystray, xystray, netwmpager, skippy, ObConf, tabbed, lsw, wmname, xtitle, xtermcontrol, xsettingsd, clipnotify, dzen, xnots, xwrits, dclock, xosview, vdpauinfo, read-edid, grabc, sxcs, sct, alock, xxkb, xsetleds, imwheel, x2x |
| `@yoicore-sysadmin` | 35 | 369 | ccze, colorized-logs, cronolog, fetchlog, logmon, Logwatch, socklog, syslog-summary, tenshi, xtail, apg, makepasswd, integrit, tmpreaper, lib_users, dio, pprocm, procinfo-ng, pydf, whowatch, prctl, GNU Stow, yadm, dcfldd, dog, bar, apply-default-acl, daemonize, chrootuid, ucspi-tcp, conspy, setserial, arch-chroot, moor, nawk |
| `@yoicore-perl-libs2` | 35 | 470 | XML-RSS, XML-Feed, XML-Atom, XML-DOM, XML-XPathEngine, XML-TreePP, XML-Generator, XML-SAX-Writer, HTML-Strip, HTML-Scrubber, HTML-TableExtract, HTML-FormatText-WithLinks, DateTime-Format-Natural, -Flexible, -HTTP, -Mail, -W3CDTF, Data-ICal, Date-Simple, Email-Valid, Email-Address, Email-Reply, Text-Levenshtein, String-ShellQuote, String-Util, Number-Format, Number-Bytes-Human, Statistics-Descriptive, Set-Object, Graph, File-ReadBackwards, IO-All, Spreadsheet-XLSX, MCE, Log-Any |
| `@yoicore-clibs2` | 35 | 329 | aixlog, popl, json11, picojson, jwt-cpp, pystring, crossguid, liblzw, heatshrink, libmowgli, TomsFastMath, FXdiv, psimd, c-siphash, c-stdaux, libestr, libee, libfastjson, libdatrie, libmba, libtar, libxdiff, libstroke, mdns, nmeap, shhopt, skalibs, libowfat, editline, udis86, libwapcaplet, libparserutils, ls-qpack, libsecp256k1, libinjection |
| `@yoicore-perl-libs3` | 35 | 409 | Config-Any, Config-Simple, Config-Crontab, Const-Fast, Convert-BER, Convert-TNEF, Convert-UU, Data-UUID, Data-HexDump, Data-Page, Date-Pcalc, Date-Range, Digest-CRC, Digest-MD4, Email-Date, Email-Find, File-LibMagic, File-Type, File-chmod, Filesys-Df, HTML-Clean, HTML-FillInForm, HTML-Table, HTTP-Server-Simple, Hash-MoreUtils, IO-Pager, IO-Tee, Image-Info, JSON-Parse, Math-Round, Net-CIDR, Nmap-Parser, Set-IntSpan, String-Approx, Text-Soundex |
| `@yoicore-pylibs4` | 35 | 344 | absl-py, aniso8601, ansi2html, asn1crypto, astor, autopep8, beartype, bracex, colour, configupdater, deepmerge, dictdiffer, diff-match-patch, dominate, email-validator, feedgenerator, fsspec, hachoir, inflection, jsondiff, junit-xml, mechanize, multipledispatch, oauthlib, Pebble, pefile, pysrt, roman, RPyC, rsa, semver, tblib, unidiff, uritemplate, Waitress |
| `@yoicore-netlibs` | 35 | 501 | libupnp, gupnp-av, libdmapsharing, libmicrodns, c-client, libESMTP, canlock, libtlsrpt, ldns, libasr, libotr, libsignal-protocol-c, libgadu, Meanwhile, Paho MQTT C, rabbitmq-c, libecap, libident, libnetfilter_acct, libnetfilter_log, liboping, librouteros, RTRlib, radcli, libntlm, SRT, net6, WvStreams, libsearpc, libhubbub, pacparser, uhttpmock, msgraph, libisds, BibleSync |
| `@yoicore-medialibs` | 35 | 425 | SBC, LDAC, libfreeaptx, iLBC, bcg729, SpanDSP, libfishsound, libkate, libmms, libshout, DUMB, libtimidity, libsmf, reSID, libresidfp, libcue, libsoundio, RtAudio, libbs2b, libpgf, libnsbmp, librosprite, libemf, libeot, libxmi, imlib, AAlib, Compface, libmp4v2, vid.stab, aribb24, libdvbcsa, libchdr, GLFW, libuninameslist |
| `@yoicore-perl-libs4` | 35 | 357 | File-MMagic, File-Copy-Link, File-Copy-Recursive-Reduced, File-NCopy, File-Path-Expand, File-Sync, LockFile-Simple, rename, Data-GUID, Data-Hexify, Date-Leapyear, Lingua-EN-Numbers-Ordinate, Math-Base-Convert, Math-Calc-Units, Math-Random, Set-Scalar, Statistics-Basic, Tree-DAG_Node, String-Ediff, String-Truncate, Text-Format, Text-Patch, Text-Quoted, Text-Shellwords, URI-Find, XML-Dumper, IO-CaptureOutput, IO-Interactive, Term-ANSIScreen, Term-ReadPassword, Proc-Simple, Sys-SigAction, Unix-Syslog, Net-IP-Minimal, Linux-DesktopFiles |
| `@yoicore-pylibs5` | 35 | 376 | arpeggio, funcparserlib, kaitaistruct, boolean.py, canonicaljson, dict2xml, untangle, rencode, Serpent, u-msgpack-python, thrift, immutables, uuid6, zipstream-ng, fuzzywuzzy, pylev, jaconv, merge3, whatthepatch, wcmatch, colorful, colorclass, munkres, objgraph, path, pyaes, PyRSS2Gen, python-utils, retry-decorator, simpleeval, imaplib2, uvloop, YAPF, yappi, zxcvbn |
| `@yoicore-medialibs2` | 35 | 514 | alsa-oss, ALURE, bio2jack, fidlib, Freeverb3, libdolbyb, libsbsms, LibXtract, libkeyfinder, libsidplayfp, LVtk, STK, libcdaudio, gavl, libquicktime, SMPEG 2, libdovi, libaacs, libdc1394, libtiger, giblib, libAfterImage, libbsb, librtprocess, plotutils, SGE, stimg, libgpod, libnjb, libirman, libjsw, libgii, libclastfm, flickcurl, OpenFEC |
| `@yoicore-devutils` | 35 | 345 | bsdiff, diffball, vbindiff, dwdiff, numdiff, imediff, wiggle, bbe, CCCC, cloc, cdecl, cgvg, GNU Global, min-cscope, cppi, gpp, unifdef, makeheaders, GNU indent, colorgcc, CppTest, CppUTest, Cram, CUnit, DejaGnu, shUnit2, pscan, RATS, Splint, ELFkickers, libtree, gprof2dot, smem, lockrun, GNU shtool |
| `@yoicore-rustgo` | 30 | 349 | bindgen, cbindgen, cargo-nextest, sccache, btfdump, blazesym_c, rinstall, pkgcruft, pkgcraft-tools, xsv, rpick, yq, fq, sh, vgrep, git-credential-gopass, gopass-hibp, gopass-jsonapi, gopass-summon-provider, hcloud, go-jira, gitlab-cli, tea, src-cli, datree, gitlab-ci-linter, woke, stripe-mock, web_page_replay_go, gif2png |
| `@yoicore-pytest` | 35 | 370 | pytest-asyncio, -cov, -mock, -xdist, -timeout, -rerunfailures, -forked, -check, -console-scripts, -custom-exit-code, -datadir, -datafiles, -describe, -env, -expect, -fixture-classes, -lazy-fixtures, -freezer, -helpers-namespace, -home, -httpbin, -httpserver, -httpx, -localserver, -ordering, -param-files, -plus, -regressions, -subprocess, -subtests, -xprocess, -tap, -bdd, -golden, -recording |
| `@yoicore-pytestlibs` | 35 | 396 | mock, flexmock, pretend, doublex, kgb, pyfakefs, python-dbusmock, responses, requests-mock, respx, aioresponses, Hypothesis, syrupy, PyHamcrest, sure, re-assert, ddt, parameterized, fixtures, testtools, nose2, lit, flaky, manuel, zope.testing, unittest-mixins, testpath, scripttest, process-tests, trustme, types-docutils, types-psutil, types-python-dateutil, types-setuptools, Radon |
| `@yoicore-doctools` | 34 | 633 | libwpd, libwpg, libwps, libmwaw, libabw, libstaroffice, libetonyek, libebook, libodfgen, libepubgen, writerperfect, wv2, libgxps, liblangtag, libexttextcat, libnumbertext, diff-pdf, pdf2html, pdfminer, Paper Clip, pspresent, xml2doc, Sablotron, HTML 4.01 DTD, simplified DocBook DTD, htmlmin, cssmin, blahtexml, mathtex, Natural Docs, idnits, xml2rfc, cb2bib, tabler |
| `@yoicore-sound-extra` | 35 | 531 | abcm2ps, abcMIDI, alacenc, alsa-tools, Aqualung, aseqview, audiotag, BruteFIR, DarkIce, dir2ogg, Flake, gtick, id3ted, id3tool, JACK Rack, liblc3, madplay, modplugtools, mp3check, mp3splt, mp3wrap, mpg321, normalize, ogmtools, pamix, pavucontrol-qt, pulsemixer, sndio, TwoLAME, VLevel, wavbreaker, WildMIDI, xwax, ttaenc, mp3blaster |
| `@yoicore-graphics-extra` | 35 | 644 | aewan, AnsiLove, aview, CairoSVG, Curtail, dpic, Engauge, fbgrab, flam3, fondu, Gnofract 4D, gnuclad, icon-slicer, igal, KGraphViewer, llgal, Metapixel, mkbold-mkitalic, mscgen, MyPaint, pngnq, pngrewrite, scrot, ttfautohint, xdot, Xfig, xli, XPaint, XSane, sane-frontends, Überzug, dvbsnoop, mpgtx, RTMPDump, sub2srt |
| `@yoicore-sys-extra` | 35 | 506 | Augeas, HardInfo, mcelog, rasdaemon, Supervisor, usbview, XStow, BleachBit, mawk, man2html, pcsc-tools, pmount, blktrace, di, disktype, gpart, mmc-utils, partimage, bcache-tools, erofs-utils, fatsort, gt5, hfsutils, lsscsi, mtd-utils, quota, squashfs-tools-ng, udftools, xcp, libeatmydata, Dislocker, at, incron, schedtool, xjobs |
| `@yoicore-app-extra` | 35 | 326 | afio, lcab, par2cmdline-turbo, rzip, unadf, unp, UPX, xDMS, bin2iso, nrg2iso, uif2iso, bvi, dhex, hexcurse, hexedit, JOVE, moe, QEmacs, vile, beep, cw, devtodo, gcal, GNU Interactive Tools, lockfile-progs, pal, splitvt, symlinks, ttyload, uptimed, vlock, ytree, fzy, pastebinit, bdf2psf |
| `@yoicore-sound-extra2` | 35 | 499 | alac_decoder, alsamixergui, AlsaPlayer, apulse, aumix, awesfx, aylet, bplay, cdplay, cdtool, dagrab, dcadec, dcd, fapg, icecream, mcdp, meterbridge, mp32ogg, mp3asm, mpfc, ogg2mp3, orpheus, rawrec, rexima, saydate, setmixer, sexypsf, smixer, taginfo, tagtool, tooLAME, vbrfixc, vkeybd, vsound, wavsplit |
| `@yoicore-graphics-extra2` | 35 | 536 | cellwriter, clockphoto, crwinfo, duhdraw, GIMP arrow brushes, gozer, jigl, mkgallery, monica, photopc, pngtoico, quat, rotoscope, sfftobmp, VIPS, chaplin, cpvts, Dirac, dvdimagecmp, flvstreamer, HEVC HM, Movit, mpeg-tools, rovclock, setpwc, uShare, vamps, xvid4conf, Evolvotron, fireflies, rss-glx, xsnap, ico, xgc, xrectsel |
| `@yoicore-sys-extra2` | 35 | 434 | chroot_safe, clsync, conserver, genromfs, hddtemp, passook, ranpwd, sxid, tmpwatch, verynice, collectl, daisydog, idle3-tools, preload, xinetd, aoetools, buffer, vblade, cramfs, cryptmount, genext2fs, genfstab, growpart, hfsplusutils, mhddfs, mtpfs, quotatool, cronutils, ftop, LatencyTOP, memwatch, numad, prll, libfaketime, libstatgrab |
| `@yoicore-app-extra2` | 35 | 330 | arc, bsdsfv, deb2targz, lzma, mscompress, pure-sfv, torrentzip, xar, zoo, b5i2iso, daa2iso, dumpet, extract-xiso, geteltorito, iat, aee, e3, ee, HT editor, hyx, shed, binclock, cdargs, clockywock, cpipe, cstream, empty, hastyhex, hilite, jot, leave, linux-logo, lxsplit, pipeworks, rl |
| `@yoicore-sound-extra3` | 35 | 527 | volwheel, terminatorX, rip, vlorb, mp3c, sidplay, bristol, gmorgan, horgand, timemachine, synaesthesia, streamtranscoder, oggtst, multimux, gom, AMB, FIL, MCP, REV, VCO and CMT plugins, ladspa-bs2b, swh-lv2, ir_lv2, hexter, xsynth-dssi, x42-avldrums, vamp-aubio-plugins, fmtools, podracer, scmpc, tempest_for_eliza, gimmix, glurp, ripperX |
| `@yoicore-x11-extra` | 35 | 420 | blinkenthemes, blinkentools, matroxset, Open Clip Art, Propaganda, xditview, beforelight, listres, rstart, sessreg, smproxy, viewres, x11perf, xbiff, xcmsdb, xdriinfo, xisxwayland, xkbevd, xkbprint, xlsatoms, xmore, xpr, xrefresh, xrestop, xsm, xstdcmap, xvidtune, xvinfo, lndir, rendercheck, trayer, wininfo, xbattbar, xcalendar, xrootconsole |
| `@yoicore-sys-extra3` | 35 | 426 | ide-smart, pwcrypt, fifo-cronolog, chname, syscriptor, iotools, dnotify, scsiping, tapecat, mpt-status, whdd, treesize, mp3fs, watchpid, wait_on_pid, arrayprobe, cciss_vol_status, clrngd, fxload, hotplug2stdout, ifplugd, makedev, netplug, pnputils, radeontool, readahead-list, megactl, viaideinfo, raid-check, sedutil, arm-fdisk, mac-fdisk, diskdev_cmds, fuse-exfat, reiserfsprogs |
| `@yoicore-app-extra3` | 35 | 329 | funzix, gaffitter, dav, curses-hexedit, fe, lpe, ng, emact, color, delay, lsx, mvcase, ondir, race64, tpipe, vcp, ddate, datefudge, bfr, calendar, birthday, countrycodes, away, cdircmp, cdspeed, chkcrontab, detachtty, dvorak7min, fmawk, geekcode, i2bits, interceptty, mencal, perltrash, regex-markup |
| `@yoicore-perl-extra` | 35 | 386 | Algorithm-Annotate, Algorithm-C3, Algorithm-Munkres, Array-RefElem, AtExit, Bit-Vector-Minimal, CGI-Simple, CPAN-Changes, CSS-Squish, Cache-Simple-TimedExpiry, Calendar-Simple, Carp-Always, Class-C3-XS, Class-Container, Class-Default, Class-Factory-Util, Class-Virtual, Class-WhiteHole, Clone-PP, Crypt-CAST5_PP, Crypt-RIPEMD160, Crypt-Twofish, Cwd-Guard, DBIx-ContextualFetch, Data-Dump-Streamer, Data-Hierarchy, Data-Structure-Util, Devel-CheckBin, Devel-Cycle, Math-Spline, Math-Vec, Module-Find, Net-IPv4Addr, PostScript-Simple, Set-Infinite |
| `@yoicore-python-extra` | 35 | 338 | aioitertools, aiounittest, ansicolor, argparse-addons, atomicwrites, atpublic, authres, binaryornot, capturer, click-help-colors, click-plugins, colored-traceback, configshell-fb, deprecated, docstring-parser, EasyProcess, entrypoint2, ephemeral-port-reserve, funcy, iniparse, IPy, iso8601, iterable-io, jaraco.path, jdcal, rfc6555, siphash24, spake2, subprocess-tee, url-normalize, urwidtrees, vine, wurlitzer, zc.lockfile, zope.event |
| `@yoicore-sound-extra4` | 35 | 528 | GStreamer plugins lame, twolame, speex, wavpack, a52dec, amr, bs2b, cdio, chromaprint, dts, dv, faad, flac, ladspa, ldac, lv2, modplug, mpeg2dec, mpg123, opus, oss, shout2, soundtouch, voaacenc and voamrwbenc, darksnow, gstreamripper, erec, GNUMP3d, PeerCast, vamp-libxtract-plugins, din, cvoicecontrol, rcenter, tudor-volumed |
| `@yoicore-x11-extra2` | 35 | 490 | bbdate, bbrun, bbtime, chgres, gbase, xcb, xkbd, xsri, wmCalClock, wmMatrix, wmSMPmon, wmapm, wmapmload, wmappl, wmbattery, wmbinclock, wmblob, wmbutton, wmcalc, wmclock, wmclockmon, wmcp, wmcpuload, wmcube, wmdots, wmfire, wmfishtime, wmfortune, wmifinfo, wminet, wmix, wmload, wmmemload, wmmoonclock, wmnd |
| `@yoicore-sys-extra4` | 35 | 538 | analog, logsentry, metalog, apachetop, evtxtools, petrovich, radmind, watchfolder, diradm, superadduser, killproc, daemontools, runit, ucspi-unix, TCP Wrappers, minicoredumper, apmd, audio-entropyd, biosdevname, isapnptools, pcmciautils, nvclock, hibernate-script, paxctl, fix-gnustack, noexec, libzbc, libzbd, open-isns, tgt, io-scheduler-udev-rules, cachefilesd, progsreiserfs, bashmount, ctmg |
| `@yoicore-app-extra4` | 35 | 509 | pdv, tarsync, vimball, zisofs-tools, burncdda, cdcat, regionset, ccsh, quoter, localshell, pdsh, rrs, soapbox, bogosort, htag, pep, wscr, supercat, extract_url, actkbd, esekeyd, joy2key, joymouse, hashalot, rotix, shash, stan, plod, terminal-colors, tmux-mem-cpu-load, ansiweather, fsniper, GNU Hello, jail, note |
| `@yoicore-perl-extra2` | 35 | 327 | Acme-Damn, Algorithm-Dependency, Boulder, Business-Hours, CGI-FastTemplate, Chatbot-Eliza, Class-Trigger, Color-Library, Convert-BinHex, Crypt-SmbHash, Data-Diver, Data-Random, Data-ShowTable, Date-ICal, Devel-Hide, Digest-GOST, Env-Path, Exporter-Lite, File-Sort, Filesys-DiskSpace, FreezeThaw, Getopt-Mixed, Hash-Ordered, Hook-LexWrap, IO-LockedFile, Linux-Pid, MD5, Math-Utils, Roman, Shell-Command, Stat-lsMode, Tie-Simple, Want, XML-Mini, meta |
| `@yoicore-python-extra2` | 35 | 341 | apipkg, argh, bincopy, chainstream, cjkwrap, clint, cookies, datastructclass, doit, eradicate, fastimport, filebytes, forbiddenfruit, genty, iocapture, jsonext, kaptan, littleutils, looseversion, makefun, mergedict, nest-asyncio, parver, pastel, pbkdf2, pickleshare, pid, pluginbase, poyo, pyDes, progressbar2, python-editor, Routes, statsd, tempora |
| `@yoicore-x11-extra3` | 35 | 473 | allin1, asclock, asmem, asmon, astime, bfm, bubblemon, wmSun, wmacpi, wmbiff, wmcliphist, wmdrawer, wmfrog, wmget, wmifs, wmitime, wmmaiload, wmmenu, wmmon, wmmon+smp, wmnet, wmpager, wmpinboard, wmpop3lb, wmpower, wmppp, wmsmixer, wmswallow, wmsystray, wmtimer, wmtop, wmtz, wmudmount, wmweather, wmwifi |
| `@yoicore-sys-extra5` | 35 | 467 | ananicy, djbdns-logparse, gtkdiskfree, lnxhc, usermode-utilities, vzquota, gtk-splitter, libpar2, reoback, sarab, bashmark, cpuburn, httperf, interbench, pipebench, tiobench, cmospwd, examiner, memdump, tpb, onerng, uam, xmbmon, otpcalc, pam_dotfile, pam_mktemp, pam_require, skey, pwdb, bin86, dev86, dwz, sparse, libhx, libtermcap-compat |
| `@yoicore-app-extra5` | 35 | 579 | ckermit, conmux, digitemp, bottlerocket, inputlircd, mx5000tools, rioutil, transfolio, multicd, dieharder, gpg-ringmgr, jitterentropy, keylookup, libscrypt, quickcrypt, xor-analyze, jargon, vilearn, zsh-lovers, ding, tkinfo, CRF++, ebook2cw, dia2code, xvile, sc-im, tkpasman, Astrolog, kanatest, muttprint, NUT, oneko, tmux-xpanes, XBoing, QStat |
| `@yoicore-perl-extra3` | 35 | 368 | App-pwhich, Array-Window, Audio-FLAC-Header, Audio-Wav, Authen-DigestMD5, Authen-Htpasswd, Class-Member, Class-XPath, Config-Grammar, ConfigReader, Crypt-DES_EDE3, Crypt-Simple, Data-Types, Data-Utilities, DelimMatch, Devel-SmallProf, Exporter-Cluster, File-Slurp-Tiny, File-Stat-Bits, File-Tempdir, Filesys-Statvfs, Geography-Countries, Getopt-ArgvFile, HTML-FromText, HTML-SimpleParse, IO-SessionData, Jcode, Lingua-Stem-Fr, Module-Path, Perl6-Junction, Term-Screen, Text-German, Text-Wrapper, Tie-Cache, Unix-Getrusage |
| `@yoicore-python-extra3` | 35 | 345 | autopage, backrefs, bluelet, cachelib, casttube, configclass, cwcwidth, dj-database-url, dj-email-url, dj-search-url, extras, jaraco.itertools, jaraco.logging, jaraco.stream, jinja2-time, json-rpc, jsonpatch, jsonrpclib, legacy-cgi, logutils, multipart, noiseprotocol, patch-ng, pdfrw, python-mimeparse, random2, rply, seedir, sgmllib3k, speg, terminaltables3, unpaddedbase64, verboselogs, Yapsy, zope.deprecation |
| `@yoicore-net-extra2` | 35 | 415 | arpoison, bing, bwmon, cutter, dhcpdump, fprobe, fwlogwatch, ifstatus, ipaudit, iptstate, ISIC, knocker, netselect, nettop, prettyping, raddump, ssmping, synscan, tcping, tcpreen, tcptraceroute, thrulay, aggregate, dhcping, ipsorcery, nat-traverse, ndisc6, netstat-nat, pen, redir, rinetd, sock, whatmask, 6tunnel, corkscrew |
| all of the above | 4154 | 6911 | `@system` is 325 since harfbuzz[icu] (C46) and pillow[webp,tiff,lcms] (C47) |

Dropped while building the sets, with the reason: neovim's first attempt
(fixed by a per-package LuaJIT target, C42), ncdu (needs an unstable zig),
flatpak (gtk-doc needs docbook-sgml-dtd-3.0), libreoffice-bin (needs
libxml2 < 2.14), gnome-disk-utility (libcanberra has no gtk3 flag),
shellcheck (Haskell, no stable keyword), direnv and the Inter font (not in
Gentoo), uv (heavy Rust build), lxc (needs libcap[static-libs], libcap is in `@system`),
borgbackup (its msgpack bound conflicts with pip's), gnome-characters and gnome-weather (gjs needs
spidermonkey, a second LLVM and Rust), loupe (not in Gentoo); zoxide, micro, duf, zellij, difftastic, ugrep (no stable keyword),
dust, hyperfine, tealdeer, lazygit, glow, tokei, entr, watchexec (not in Gentoo),
sl (non-free
license), aisleriot (not in Gentoo), easyeffects (KDE frameworks),
helvum (needs clang 21), mkvtoolnix (needs Ruby), qpwgraph (no stable keyword),
lynis (no stable keyword), rkhunter (needs lsof[rpc], lsof is in `@system`), pam_u2f
(elogind/pam build cycle stage0 cannot break), ruby (its only stable slot pulls about 59
packages), elixir (needs erlang < 29, the only stable erlang is 29.0), thermald (gtk-doc needs
docbook-sgml-dtd-3.0), brightnessctl, edid-decode, stress-ng, hexchat (not in Gentoo), supertux, wesnoth,
nethack, angband, freeciv, pingus, neverball, openttd, sgt-puzzles, scummvm,
frozen-bubble, kakoune (no stable keyword), blobwars (non-free data), hugo and kitty (Go build cycle), kanshi, wayvnc, wf-recorder, ddcui (no stable
keyword), foot, fuzzel, alacritty, wlr-randr, wtype, cliphist (not in Gentoo), zynaddsubfx (pulls Ruby and ~40 gems), fastapi and nox (no stable keyword),
fabric, pre-commit, ruff, hatch (not in Gentoo), pcmanfm (no stable keyword),
gnome-tweaks and gnome-power-manager (docbook-sgml-dtd-3.1), nautilus (localsearch,
spidermonkey, LLVM 21), gnome-disk-utility (libcanberra has no gtk3 flag, checked again), libguestfs (heavy),
swtpm (needs gnutls[pkcs11,tools], gnutls is in `@system`), strawberry, shotcut,
avidemux, copyq, headscale, git-extras, lolcat, datamash (no stable keyword), forgejo, glab, direnv,
watchexec, visidata, tealdeer, croc, magic-wormhole (not in Gentoo), dolphin (FatFs license), ppsspp (non-free JSON license), snes9x, dgen-sdl, dinero, xtrs (non-free or
non-commercial licenses), dosbox-staging, fceux, nestopia, stella, hatari, desmume, mupen64plus, openmsx, fuse,
mame, bochs (no stable keyword), retroarch, duckstation, rpcs3, basiliskII (not in Gentoo), lha (non-free license), vorta, kopia, timeshift, pika-backup, partclone (not in
Gentoo), scalpel, archivemount, fuse-zip, aerc, khal, vdirsyncer, senpai (no stable keyword), gajim
(needs flit-core < 4), deluge (forces USE python on boost), bitlbee (needs Python 3.13), alot,
offlineimap, sylpheed, linphone (not in Gentoo), ghdl (needs a gcc Ada toolchain), kicad (wxGTK[webkit],
OpenCASCADE, boost[python]), gcompris, tuxmath, tuxtype, celestia, xboard, gnubg, pychess (no stable
keyword), qucs-s, verilator, fritzing (not in Gentoo). stellarium, once dropped for glm's HappyBunny
license, is in `@yoicore-edu`: glm is `|| ( HappyBunny MIT )`, and MIT satisfies `ACCEPT_LICENSE=@FREE`.
dblatex (imagemagick USE changes; TeX Live itself is in `@yoicore-tex` since C46); asciidoctor (no Ruby
target), docbook-sgml-utils (needs docbook-sgml-dtd-3.1), man-pages-posix (non-free `freedist`),
weasyprint (pillow[jpeg2k]), chktex, lacheck, ocrmypdf
(not in Gentoo). prusaslicer, superslicer, kicad
(wxGTK[webkit]), blender (needs Python 3.13), netgen (REQUIRED_USE), gmsh, paraview, librepcb
(no stable keyword), meshlab, cura, orca-slicer, qcad (not in Gentoo), postgis (stable 3.5 stops at PostgreSQL 17), xapian-omega (pulls libreoffice), mycli, duckdb,
influxdb, csvkit (no stable keyword), gforth, haxe, rakudo, janet, chibi-scheme (no stable keyword), julia, ldc2, dmd, chez-scheme,
gnu-smalltalk (not in Gentoo), ibus and its engines (stable ibus needs dbus[X], dbus is in `@system` with -X; fcitx5
covers the same languages), aspell-nl (non-free `freedist`), mozc (needs bazel), fcitx-mozc, uni2ascii
(not in Gentoo). nodejs was not attempted. Mobile set: scrcpy, jmtpfs, go-mtpfs, entangle, bluez-tools and gtkpod (no stable keyword); idevicerestore, gtkam, obexftp, wammu, android-file-transfer (not in Gentoo). Boot set: refind (needs gnu-efi < 4), bcachefs-tools (needs clang 21, not stable), efitools (File-Slurp not stable), os-prober (needs grub[mount], grub is in `@system`), shim (a signed binary), limine and fatresize (no stable keyword). Accessibility set: mbrola, Festival's speech-tools and julius (non-free licences), KDE's kmag/kmouth/kmousetool/kontrast (~35 KDE Frameworks), emacspeak (no Emacs), edbrowse, xkbset, xcape (no stable keyword); fenrir, onboard, dasher, rhvoice, pico (not in Gentoo). Radio set: tqsl (LOTW licence), chirp (Python ≤ 3.12), svxlink (libgpiod 1), dump1090 (ncurses[tinfo], an `@system` USE change), gnuradio, js8call, wsjtx (Fortran), qlog (QtWebEngine), cqrlog (Free Pascal); gqrx, rtl_433, direwolf, multimon-ng, inspectrum (no stable keyword). GIS set: osm2pgsql (postgis 3.5 lacks PostgreSQL 18), gnome-maps (gjs needs LLVM 21), osm-gps-map (libsoup 2.4), qmapshack (QtWebEngine), mkgmap, josm, gpsprune (Java or binaries), marble (KDE); qgis, viking, foxtrotgps, merkaartor, GeographicLib (no stable keyword). Terminal set: ncdu (2.x needs zig), ghostty (zig), gnome-terminal, terminology, mate-terminal (desktop stacks); wezterm, zellij, abduco, zoxide, micro, kmscon (no stable keyword); tilix, cool-retro-term, lf, glow, yazi (not in Gentoo). Photo set: shotwell (webkit-gtk), digikam, krita (KDE), pinta (.NET); entangle, qimgv, loupe (no stable keyword); luminance-hdr, nsxiv, rapid-photo-downloader (not in Gentoo). Electronics set: kicad 10 (wxGTK[webkit]: kicad 9 kept), klayout (Ruby), magic (Python ≤ 3.12), geda (Guile 2.2), ghdl (Ada), logisim-evolution (Java); sigrok, pulseview, stlink (no stable keyword); yosys, verilator, xschem, fritzing (not in Gentoo). Perl set: DBIx-Class, Net-SSH2 (no stable keyword); Dancer2, Starman, Carton (not in Gentoo); Dist-Zilla (heavy).

Size compared with other distributions (2026-12-21): `repo/yoicore` has 6910
packages (6938 ebuilds).
Arch Linux has 15,808 binary packages in core + extra + multilib
(archlinux.org/visualize: core 300, extra 15,324, multilib 184; split packages
count once per binary, so its number of source packages is lower) and 130,576
in the AUR; Gentoo has 19,450 packages at fd46fd0. yoiCore is therefore about
44 % of Arch's official repositories and 36 % of Gentoo; any Gentoo package can
be added with `tools/import_gentoo.py` (`--master` for overlays, as for COSMIC, C37).

Not measured: build time and disk use of these sets. They are not part of
the MVP gate (J2.2, J5.4), which only covers `@yoicore-reference`.


---

## 5. Cut order if late or over budget

The cheapest cuts come first. Each cut is recorded in this file with its
date and reason.

1. Drop the `--source` half of J5.3 for M packages; keep it for S and L.
2. Drop `btrfs-progs` from the reference set, and btrfs from the installer
   menu.
3. Drop BIOS boot. Keep UEFI only (J4.1 and half of J4.6).
4. Drop `openssh` and `cmake`, and anything that depends only on them.
5. Replace building `vanilla-kernel` with a minimal custom kernel config for
   QEMU only.
6. Last resort: skip the optional `--emptytree` rebuild of `@system` at J2.

The following are **never cut**:

- live ISO;
- TUI installer (ext4 + GRUB + user + sudo);
- building from source;
- `yoi install`, `yoi remove`, `yoi update` and `yoi search`;
- GPG verification of the repository and of binpkgs;
- the 60 GB constraint.

---

## 6. After the MVP (not scheduled)

| Item | Depends on |
|---|---|
| **yoi 2** (first item after the MVP, maintainer's decision 2026-12-19, architecture C50): binary-only package manager in Rust, pacman-like; the client never compiles | Started 2026-12-20 (`yoi2/`, see changelog); signature checks, install scripts and sets done; tested on the published binhost (the full desktop, 180 packages, into the ISO's system image); first pacman comparison done (see changelog 2026-12-21); missing: a binhost with the whole system, same-package comparison |
| Graphical stack (Wayland compositor, Mesa) | MVP; disk budget re-measured |
| Desktop environment and desktop rolling policy (`sets/base`) | graphical stack |
| Binary mirrors + signed, expiring index | ADR-2 |
| A/B updates, Btrfs snapshots | installer v2 |
| Containers | kernel config, userland tools |
| Deterministic GPKG, independent rebuilder | ADR-4 |
| Public repository, website, releases | explicit approval |

---

## 7. Changelog

| Date | Change |
|---|---|
| 2026-12-18 | Initial plan (v0.1). Pilot not run. |
| 2026-12-18 | §4.1: `@yoicore-reference` set created and resolved (142 counted runtime packages, 213 built). |
| 2026-12-18 | §4.1: first measured closure of `@system` (103 counted runtime packages after trimming). J2.2 and the counting rule now bound the named packages; the closure is bounded by the 54 GB gate. |
| 2026-12-18 | v0.2: J0 passed (§2.1, §3.1); J2.3 counting rule C32 and `make pkgcheck`; `gpkg_verify.py` for J1.5; test package `fail-on-v3` for J3.6. |
| 2026-12-18 | §2.1: bootstrap running on GitHub Actions (C36); J2.3 rerun on the enlarged repository. §4.2: package sets cli, apps, net, dev, fonts, admin, media, gfx and desktop. |
| 2026-12-18 | §4.1, §4.2 re-measured on the whole resolved graph (`close_deps.py --list`): the merge list emerge prints stops at the first build-time cycle, so earlier counts were low. `@system` is 321 packages (not 279); reference set 361 built, 187 counted at runtime (not 213 / 142). §2.1: chain 50393301005 failed at `emerge --version` (no `/usr/bin/python` in LFS), fixed; failed steps keep their checkpoint. |
| 2026-12-19 | C46: `media-libs/harfbuzz icu` in the profile (maintainer's decision) so TeX Live builds; `@system` 321 → 322 (`dev-libs/icu`). `@yoicore-tex` set added. |
| 2026-12-19 | C47: pillow with webp, tiff and lcms (maintainer's decision); `@system` 322 → 325 (libwebp, tiff, lcms; their OpenGL tools off). inkscape, matplotlib, pdfarranger and freecad added to their sets. |
| 2026-12-19 | §2.1: chain 50409245817 failed at `fetch` (build-time cycle on the host); `fetch-distfiles.sh` now fetches the whole resolved graph. Local dry run of the `sandbox` and `system` phases (Portage 3.0.84): separate configuration root for the stage3, Python 3.14 built in stage0, meson/Portage/alternatives provided (architecture C48). The yoi source archive is now copied into DISTDIR, and `make lint-dist` checks its Manifest. |
| 2026-12-19 | §4.2: `@yoicore-mobile` (16) and `@yoicore-boot` (19); all sets resolve to 2469 packages, the repository has 2487 (≈16 % of Arch). §2.1: step 2 of chain 50409245817 passed `fetch`, then failed on `gtar` (not in LFS); the failed `sandbox` phase had been stamped as done, because `set -e` did not hold in phase functions; both fixed. |
| 2026-12-19 | §2.1: steps 3–9 of chain 50409245817 fixed, one at a time, the gaps between LFS and the ebuilds (missing key, shadow files, lzip unpacker, ncurses/bzip2 `.pc`, bzip2 and getopt-long links). Step 9 failed on Perl: modules built against LFS's 5.42 were invisible to the 5.44 Portage installed; `dev-lang/perl` is no longer provided, and the `system` phase rebuilds stranded modules first. Step 10 passed that (rebuilt 5 modules, 50 more packages) and reached glibc, the first package built into the stage3 ROOT: it calls `x86_64-pc-linux-gnu-gcc`, which LFS does not install; stage0 now gets `${CHOST}-` links to its toolchain. Step 11 built glibc and gcc into the stage3 (56 packages, 2 h 23 min), then failed on pam in "/": LFS has no `gettext` program. gettext is no longer provided; two cycles this opens (attr ↔ gettext, libxcrypt ↔ perl) are broken by `package.use.stage0`, USE for "/" only. Dry run: @system resolves, 449 packages. Step 12 got pam and gettext into "/" (46 more packages), then failed on freetype, which runs `gmake`; stage0 gets that link too. Step 13 passed freetype and failed on Portage for the stage3: stage0's meson ran on Python 3.13, so `find_installation()` installed for 3.13 instead of 3.14; the meson wrapper now follows `EPYTHON`, as python-exec does. Step 14 installed Portage and yoi into the stage3 and stopped at 52 of 58: man-db's `chown man:man` runs in stage0, which does not know the stage3's users; a bashrc for the `system` phase copies them into stage0 before each merge. Step 15 finished the `system` phase (@system complete in the stage3); the `llvm` phase then failed at once: Portage in the stage3 could not run `mount`, installed in a real /bin because baselayout lays out merged /usr only with USE=build. baselayout now gets USE=build, and `bootstrap/merge-usr.py` merges an existing stage3 before the `llvm` phase. Step 16 got past `mount`; bash in the stage3 then could not load libgcc_s: gcc's pkg_postinst had run `gcc-config`, absent from stage0, so the ROOT has no `04gcc` env file. gcc-config now goes into stage0, and the `llvm` phase runs it and env-update for the ROOT. |
| 2026-12-19 | §4.2: `@yoicore-a11y` (23) and `@yoicore-radio` (29); all sets resolve to 2544 packages, the repository has 2561 (≈16 % of Arch, 13 % of Gentoo). `tools/close_deps.py` also counts `package.use.stage0` as cycle-breaking USE. |
| 2026-12-19 | §4.2: `@yoicore-gis` (26) and `@yoicore-term` (35); all sets resolve to 2620 packages, the repository has 2637 (≈17 % of Arch, 14 % of Gentoo). |
| 2026-12-19 | §4.2: `@yoicore-photo` (32), `@yoicore-elec` (24) and `@yoicore-perl` (71); all sets resolve to 2874 packages, the repository has 2891 (≈18 % of Arch, 15 % of Gentoo). |
| 2026-12-19 | §4.2: `@yoicore-advina` (21): gui-wm/advina 0.1.0_p20261219 (cargo, 610 crates, upstream code untouched) plus xdg-desktop-portal-wlr, wf-recorder (~amd64) and ffmpeg-compat[x264]; all sets resolve to 2884 packages, the repository has 2895. |
| 2026-12-19 | §4.2: `@yoicore-advina` grows to 36 atoms: every program advina calls; new ebuilds app-misc/brightnessctl 0.5.1, app-misc/cliphist 0.7.0 (EGO_SUM), media-fonts/outfit (advina's default font, now an RDEPEND); net-firewall/ufw imported. brightnessctl and cliphist built and run offline on the build machine. All sets: 2889; repository: 2899. |
| 2026-12-19 | Default desktop is now advina (maintainer's decision): `@yoicore-desktop` = `@yoicore-advina` + firefox-bin (561 packages); COSMIC moves to `@yoicore-cosmic`. Priority: finish the distribution (stage3, ISO, install) before adding packages. |
| 2026-12-19 | Image chain (`.github/workflows/images.yml`, `tests/ci/images-step.sh`): from the bootstrap chain's stage3, builds `@yoicore-reference` binpkgs, makes the ISO with `pipeline/make-iso.sh` inside the builder, boot-tests it on the runner (J4.1, J4.2: SeaBIOS and OVMF), then builds `@yoicore-desktop` binpkgs. Unsigned test builds; the ISO is not uploaded. `bootstrap.yml` starts it when the stage3 is packed. Tested: unpack/pack on a dummy stage3; not tested: the build phases. |
| 2026-12-19 | Decision: yoi 2 in Rust, binary-only (no compilation on user machines), to be built right after the distribution is finished (architecture C50, §6). |
| 2026-12-19 | Maintainer's answers: signing-key guide (`docs/signing.md`, C52), yoi 2 commands in plain words (C50), ISO = base + installer option "Desktop: advina" from binpkgs on the medium (C51), future hosting on Codeberg (C52). Done: installer Desktop entry and steps (62 installer tests pass), `gui-libs/greetd-openrc`, `seatd[server]`, repository snapshot in stage3 and ISO trees, desktop binpkgs on the ISO, optional CI signing (`ci-unlock.sh`, tested with a throwaway key), verify keyring built by `openpgp-keys-yoicore`. Image chain phases: ref, desktop, iso. |
| 2026-12-19 | Firmware and drivers (C53): `@yoicore-hardware` in `@yoicore-desktop` (618 packages), firmware and microcode in `@yoicore-reference` (371) and in every install; VIDEO_CARDS for AMD, Intel, NVIDIA (nouveau + nvidia-drivers), VMs. All sets: 2912 packages; repository: 2922 packages (2945 ebuilds); `@system` stays at 325. |
| 2026-12-20 | Bootstrap steps 18-19: `@system` of the stage3 and the 17 LLVM packages built (clang, lld, compiler-rt…); the phase then failed on its own check, `emerge --info \| grep '^CC="clang"'`, because `emerge --info` only prints the profile's info_vars. The check now uses `portageq envvar CC`. |
| 2026-12-20 | **Stage3 done** (chain 50409245817 step 20, run 50572955846): `stage3-yoicore-20261220.tar.zst` saved in the Actions cache (`stage3-50409245817`); compiler check `portageq envvar CC CXX LD` → `clang clang++ ld.lld` (J2.4); pack 519 s. The image chain started on it (run 50574275103). |
| 2026-12-19 | §2.1: step 3 of chain 50409245817 passed `sandbox` and built 78 packages of `@system`, then stopped at `sec-keys/openpgp-keys-yoicore`: the maintainer's public key has not been made yet (`pipeline/keys/init-keys.sh`, offline). Until it is exported, the bootstrap leaves that package out of `@system` (`-*` in `/etc/portage/profile/packages`, removed from the packed stage3), so the first stage3 ships without yoiCore's key. |
| 2026-12-20 | Image chain 50574620602, steps 1-7: fixes for `make dist` sources (yoi, installer, branding), the key package without a key (dropped from the builder's `@system`), installkernel's chroot check (documented override in the build chroots only), unsigned test binpkgs in `make-iso.sh`, `lvm2` in the live tree (dracut `dm`), a leftover medium tree, and a boot test that silently did not run (`xorriso` missing; `pipefail`). `@yoicore-reference` and `@yoicore-desktop` (advina, 285 packages in the last pass) built as binpkgs. |
| 2026-12-20 | **First ISO built and boot-tested** (step 8, run 50618779739): `yoicore-20261220-x86_64.iso`, 5 617 727 488 bytes, sha256 `4acc747b…6adad221e`; volume label YOICORE ok; login prompt BIOS 15 s, UEFI 32 s: PASS (J4.1, J4.2). Unsigned test build: its installer refuses to install (no maintainer key yet). Not tested: installation, the advina desktop on the installed system, real signing. ISO size is far above the 1.5 GB target (desktop binpkgs on the medium). |
| 2026-12-20 | ISO made lighter (architecture C54): one squashfs on the medium, live settings in a dracut module, desktop installed from the binhost by the installer (needs network); ISO and binhost published as GitHub releases of `knsumed/yoicore-releases`, download page on Cloudflare Pages (https://yoicore.pages.dev). R2 dropped (needs a payment method). Image chain restarted from the stage3 (run 50642388643). |
| 2026-12-20 | **yoi 2 started** (`yoi2/`, Rust, architecture C50): PMS versions and atoms, binhost `Packages` index with a compact binary cache, vdb read/write in Portage's format, pacman-style resolver (one version per slot, `||`, blockers, slots), parallel downloads with size and SHA512/BLAKE2B/SHA1 checks, gpkg unpacking, install with file-collision checks and `._cfg` config protection, upgrade with stale-file removal, remove with reverse-dependency check. Commands: `yoi update/install/remove/search/info/list/refresh`. Check: `make test-yoi2` (30 unit tests and 2 end-to-end tests on a local binhost: refresh, search, install, up-to-date, update, refused and allowed removal, signed-binhost refusal). First timings in the build container on a synthetic 15,808-package index (Arch's size, 7.9 MB): index refresh from a local file 60–90 ms, search 42–47 ms, resolution of 3763 packages 79–111 ms; binary 7.2 MB with signature checks (5.2 MB before). Also checked: `yoi2/tests/portage-compat.sh` (PASS): a gpkg made by Portage's own `gpkg` code is installed by yoi, Portage's vartree then lists it with its SLOT and BUILD_ID, and yoi removes it. Signatures: checked with Sequoia against the signed gpkg Manifest; tested with a throwaway key on packages signed by the test code and by Portage itself through gpg (`FEATURES=binpkg-signing`): accepted with the key, refused when unsigned, signed by another key, or with an altered member. Not tested: a real binhost and real binpkgs built by the image chain, the maintainer's real key, install scripts (`pkg_*` phases, not run, reported), comparison with pacman on the same machine. |
| 2026-12-21 | **yoi 2 against pacman**, same machine (the build container, 4 CPUs), pacman 6.0.2 from Ubuntu with Arch's core+extra (15,627 packages), no signature checks on either side, downloads already in the cache, no install scripts (pacman `--noscriptlet`, yoi `--no-scripts`). Index of the same size (yoi: synthetic 15,627-package index, `examples/synth_index.rs`), local files: refresh yoi 50–58 ms, pacman `-Syy` 20–23 ms (pacman only copies the database; it parses it at every command); search yoi 35–38 ms, pacman `-Ss` 241–248 ms. Installing from the cache into a fresh root: pacman, 291 packages (`mesa ffmpeg gtk4 pipewire wireplumber`), 1.4 GB, 5.5 s (≈255 MB/s, 53 packages/s); yoi, `@yoicore-desktop` into the ISO's system image, 180 packages, 2.1 GB, 7.3 s (≈290 MB/s, 25 packages/s), down from 12.6 s after two changes: packages are unpacked ahead in parallel (bounded) and merged in order, and the vdb counter is read from Portage's `/var/cache/edb/counter` instead of scanning the whole vdb per package. Computing MD5 sums in the unpack threads was tried and made it slower (9.4 s), so it was dropped. Not comparable yet: the two package sets differ; refresh over the network (Arch's index is compressed, 9.3 MB; Portage's `Packages` is plain text, 314 KB for 316 packages, ≈15 MB at Arch's size). |
| 2026-12-21 | **First release published** (`iso-20261220`, 1.77 GiB, unsigned; BIOS and UEFI boot PASS) in `knsumed/yoicore-linux` with the built-in token; download page redeployed. **yoi 2 tested on the real binhost** with the ISO's system image as root: `gui-wm/advina` (34 packages) in 4–18 s, `@yoicore-desktop` (180 packages, 645.6 MiB) in 103 s. Bugs found and fixed: blockers ignored USE dependencies (libglvnd "blocked" mesa); `pkg_preinst` never ran, leaving `/usr/share/X11/xkb` missing (no keyboard layouts) and acct groups uncreated, now run on the unpacked image as Portage does; no `@set` support; empty search descriptions. Checks: `make test-yoi2` (35 tests), `yoi2/tests/portage-compat.sh` (PASS: a preinst that adds a file to `${D}`, merged and owned), after the real install `/usr/share/X11/xkb` and the `seat`/`greetd` groups exist. New `install-test` workflow: installs the published ISO in QEMU/KVM (ext4, BIOS and UEFI, and the advina desktop from the binhost). Not tested: acct-user `usermod` in postinst failed only because the build container's shadow tools differ from yoiCore's; pacman comparison. |
| 2026-12-21 | **Install test PASS on `iso-20261221`** (1.77 GiB, unsigned; `install-test` run 50759922235): ext4 install in QEMU/KVM, BIOS and UEFI without a desktop, and UEFI with advina from the binhost (advina-compositor installed, dbus, seatd and greetd in the default runlevel, greetd started); hostname, root FS, firmware, `sudo -l` and root password checks pass. Fixed on the way: no `hostname` command (coreutils[hostname], net-tools -hostname), the ISO now takes `@system` with this checkout's USE and rebuilds our own 0.1.0 packages (a stale yoi-installer binpkg was reused), publishing compares SHA-256 digests (a rebuilt mesa binpkg with the same name was skipped, so its digest no longer matched the index), the missing key package is taken out of the target's `@system`, and a failing third-party apt source on the runner no longer skips the QEMU install. `iso-20261220` is broken (its installer stops at the signature check). Not tested: signed builds, real hardware.|
| 2026-12-20 | **yoi 2 runs install scripts** (architecture C50): `pkg_postinst`, `pkg_prerm`, `pkg_postrm` through Portage's `ebuild` on the vdb entry, in Portage's upgrade order; `--no-scripts`; `pkg_preinst` not run (reported). Check: `make test-yoi2` (unit test with a fake `ebuild` that records the calls: order on install, upgrade and removal, failure noted, missing ebuild noted) and `yoi2/tests/portage-compat.sh` part 2 (PASS with Portage 3.0.77: real `ebuild` runs the scripts of a Portage-made gpkg, markers written in the scratch root). Not tested: Portage 3.0.84 (needs bash 5.3, this container has 5.2), real packages with eclass-heavy scripts (e.g. `xdg_icon_cache_update`), `REPLACING_VERSIONS` not passed. |
| 2026-12-20 | Four new sets (sub-agent): `@yoicore-devops` (539), `@yoicore-wm` (623), `@yoicore-gnomeapps` (619), `@yoicore-kdeapps` (644); +249 packages, 3172 in all (yoi2 included). zoxide, duf, difftastic, kanshi, labwc, libscfg and loupe imported from ~amd64 (no stable version). Skipped: bcc/bpftrace (ncurses[tinfo]), gjs-based GNOME apps (SpiderMonkey needs LLVM 20/21), kdenlive, kdeconnect, QtWebEngine, terraform (BUSL), hyprland/niri (not in Gentoo). New `package.use` blocks for wm, gnomeapps, kdeapps; `@yoicore-desktop` (618) and `@yoicore-reference` (371) still resolve unchanged. Check: close_deps of each set and of all of them together (1173), lint, `make test`. Also `app-admin/yoi2` ebuild (cargo, 302 crates) added to the repository but not to a set: not built yet. |
| 2026-12-20 | Four more sets (sub-agent): `@yoicore-science` (671), `@yoicore-audio` (578), `@yoicore-security` (533), `@yoicore-games-extra` (546; `@yoicore-games` already exists); +276 packages, 3448 in all (3473 ebuilds). hashcat, lynis and 19 games (with OpenTTD's data, basis_universal, cglm, angelscript, grfcodec, nml, catcodec) imported from ~amd64 (no stable version, C45); lua 5.3 added as a second slot (freedroidrpg). Skipped: 0ad (SpiderMonkey 128 needs LLVM <= 21, C40), Wesnoth and Widelands, lincity-ng, X-Moto, Angband, Rocks'n'Diamonds (sdl2-mixer/sdl2-image USE changes), naev (lapack[deprecated]), PySolFC and Siril (python[tk]), extreme-tuxracer (SFML 2), frozen-bubble (File-Slurp's 9999.x version), Luanti, LMMS, Carla (not in Gentoo), zynaddsubfx (Ruby at build time), vmpk and kmetronome (qttools[designer]), csound, ecasound, lilypond + frescobaldi + denemo, kismet, a2jmidid (Python <= 3.13), mitmproxy (aioquic 1.2), tcpreplay (autogen[libopts]), rkhunter (lsof[rpc]), usbguard (Catch 2), giac (pari[threads]), nco (netcdf[-dap]), volatility3 (non-free licence). New `package.use` blocks for science, audio, security, games-extra (only packages new to the repository); `@yoicore-desktop` (618, same list) and `@yoicore-reference` (371) still resolve unchanged. Check: close_deps of each set and of the four together (1033), `make lint-ebuilds lint-layout lint-dist`, `make test`. |
| 2026-12-20 | Development repository `knsumed/yoicore-linux` made public by the maintainer: the private repository had used its 2000 free GitHub Actions minutes for December (step 2 of image chain 50642388643 was refused for billing); public repositories have free unlimited minutes on standard runners (budget 0 €). History checked before: no tokens, private keys or private e-mail. Step 2 redispatched as run 50682685618. |
| 2026-12-20 | Publishing without secrets (maintainer: « fais plus simplement, sans secret »): ISO and binhost become releases of `knsumed/yoicore-linux` with the built-in token; unsigned builds are installable (installer checks `SHA256SUMS` only, installed systems accept unsigned binpkgs) until the maintainer adds signing keys. Step 2 of chain 50642388643 had built and boot-tested a 1.76 GiB ISO (BIOS 14 s, UEFI 24 s) but could not publish it. Check: `make test` (new installer test), shellcheck. |
| 2026-12-21 | Four more sets (sub-agent): `@yoicore-writing` (604), `@yoicore-sysmon` (519), `@yoicore-net-extra` (585), `@yoicore-astro` (638); +180 packages, 3628 in all (3653 ebuilds). 34 imports from ~amd64 (no stable version, C45): Kakoune, micro, ne, CherryTree, NFO Viewer, CPU-X + libcpuid, duc, agedu, ioping, Wget2, megatools, aerc, Celestia, the AstrOmatic tools, Gnuastro, WCSTools, Funtools, Montage, emcee, lmfit (+ asteval, uncertainties), fitsio. Skipped: llpp (lablgl[glut]), calibre, Sigil, uChmViewer, ghostwriter, Texmaker, rssguard (QtWebEngine), Foliate, pdfpc, Balsa, Geary (webkit-gtk), LanguageTool, JabRef, pdftk (Java), tiptop (papi needs MPI), gnome-usage (networkmanager[vala], tinysparql[vala]), system-monitoring-center and Siril (python[tk]), Deluge (libtorrent-rasterbar[python]), aMule (wxGTK[curl]), Gajim (socksio needs flit-core < 4), s3cmd (file[python]), SCAMP (cdsclient, all-rights-reserved), PSFEx (ATLAS), iozone, nbench, ramspeed, fping, SOFA (licences not in @FREE), Zim, HexChat, uGet (not in Gentoo). New `package.use` blocks for sysmon (duc, cpu-x) and astro (sextractor, qtgraphs), only packages new to the repository; `@yoicore-desktop` (618, same list) and `@yoicore-reference` (371, same list) still resolve unchanged. Check: close_deps of each set (astro with `--allow-testing`) and of the four together (929), `make lint-ebuilds lint-layout lint-dist`, `make test`. |
| 2026-12-21 | Four more sets (sub-agent): `@yoicore-math` (755), `@yoicore-retro` (583), `@yoicore-files` (561), `@yoicore-shell` (405); +185 packages, 3813 in all (3839 ebuilds). Imports from ~amd64 (no stable version, C45): Yacas, Veusz, fityk (+ xylib), SpeedCrunch, datamash, MiniSat, Kissat; 33 of the 35 retro atoms (all but DOSEMU and xtrs) and cpptrace, libdwarf, iir1, libspectrum, exult-sound; PCManFM (+ libfm), Xfe (+ FOX 1.6), archivemount, fuse-zip, ugrep; rc, Heirloom sh, Rush, kshdb, Liquid Prompt, McFly, thefuck, peco, pet, abduco, Zellij, jo, fx, dasel, csvkit (+ agate), vit (+ tasklib), khal. Lua 5.1 added as a further slot (FCEUX). Skipped: giac (pari[threads]), PSPP and Sunflower (Python <= 3.13), gretl (gnuplot[cairo]), Kst (qttools[designer]), Snes9x, DevilutionX, PPSSPP, Dolphin, DeSmuME (licences not in @FREE: Snes9x, Sustainable-Use, JSON, FatFs, free-noncomm for agg), SLADE (freeimage[tiff], wxGTK[curl]), Stratagus (sdl2-mixer[vorbis]), unar (gcc[objc]), Caja (MATE), Krusader (KDE), bashdb (bash 5.1), lolcat (Ruby), ShellCheck (Haskell); msieve, Prover9, FORM, Mupen64Plus and gngb to keep the sets small. New `package.use` block for retro (dosbox-staging -sc55, odamex -odalaunch), only packages new to the repository; `@yoicore-desktop` (618, same list) and `@yoicore-reference` (371, same list) still resolve unchanged. Check: close_deps of each set with `--allow-testing` and of the four together (1049), `make lint-ebuilds lint-layout lint-dist`, `make test`. |
| 2026-12-21 | Four more sets (sub-agent): `@yoicore-music` (615), `@yoicore-video-extra` (646), `@yoicore-bio` (518), `@yoicore-chem` (625); +184 packages, 3997 in all (4025 ebuilds). Imports from ~amd64 (no stable version, C45): puddletag; Avidemux (+ avidemux-core, avidemux-plugins), DevedeNG, SimpleScreenRecorder, Webcamoid, untrunc; 25 of the 33 bio atoms (BCFtools pinned to 1.23.1) and PLplot; 15 of the 28 chem atoms and libpdb++. FOX 1.7 (Goggles Music Manager) and Libint 1 (PSI) added as further slots. Skipped: sound-juicer (gvfs[cdda]), whipper and flacon (sox[flac], sox < 14.6), flac123 (flac[ogg]), sidplayfp (libsidplayfp < 3), MOC, pianobar, MPlayer and xine-ui (ffmpeg-compat 4 or 6, older FFmpeg slots), Shotcut (opencv[contrib]), Pitivi and Cheese (gst-plugins-base[theora]), Kooha (pipewire[gstreamer]), Peek (ffmpeg[vpx]), Aegisub (luajit[lua52compat]), vcsi, Biopython and MDAnalysis (pillow[truetype]), mkvtoolnix (in the repository without gui, its dbus needs gui), Bowtie 2 (Python <= 3.12), AUGUSTUS (suitesparse 5 needs cholmod 3), Avogadro 2 (openbabel[json]), BLAT, FASTA, GMAP, TRF, STRIDE, FinchTV, threeV (msms-bin), PyMOL, VMD, MOLMOL, Tinker, SURF, pdbcat, probe, clashlist, cluster, suitename (licences not in @FREE). New `package.use` blocks for music (quodlibet gstreamer), bio (emboss minimal) and chem (libcifpp sqlite, fig2dev -ghostscript), only packages new to the repository; `@yoicore-desktop` (618, same list) and `@yoicore-reference` (371, same list) still resolve unchanged. Check: close_deps of each set with `--allow-testing` and of the four together (935), `make lint-ebuilds lint-layout lint-dist`, `make test`. |
| 2026-12-21 | Four more sets (sub-agent): `@yoicore-lang3` (552), `@yoicore-dev-libs` (358), `@yoicore-container` (460), `@yoicore-mail` (677); +198 packages, 4195 in all (4223 ebuilds). Imports from ~amd64 (no stable version, C45): Gforth, GnuCOBOL, Hare (+ harec, QBE), Janet, LFE, Maude (+ BuDDy), MicroPython, MLton, MoarVM, NQP, Rakudo, Nelua, pcc (+ pcc-libs), Poly/ML, SML/NJ, Bigloo, tkcon, Tklib; argparse, parallel-hashmap, sol2; CRI-O, dive, Grype, nerdctl, podman-tui, Syft, umoci, PRoot, Flux, kubeseal, minikube; grepmail, mpop, mswatch. Pinned to a `~amd64` version although a stable one exists: Elixir 1.20.5 (the stable 1.19 needs Erlang < 29) and libpqxx 7.10.7 (the stable 7.7.5 needs Python <= 3.12); doctest is the stable 2.4.12 for rspamd (< 2.5). Skipped: utop and opam (opam-installer needs opam 2.1.6, a second version), merlin (OCaml >= 5.3), PyPy (bootstrap needs PyPy 2.7), SLIB (needs a GUILE_TARGETS choice), Zig (in the repository but needs LLVM 21, C40); LXC and lxc-templates (libcap[static-libs]), Incus (LXC, raft[lz4], xdelta[lzma], squashfs-tools[lzma]), flatpak-builder (appstream[compose]), CRIU (Python <= 3.13); public-inbox (Search-Xapian needs Xapian < 2), mailgraph (rrdtool[graph,perl]), mutt-wizard (neomutt[notmuch,sasl]), amavisd-new (lha, licence not in @FREE), Thunderbird (Gecko), Evolution, Balsa, Geary (webkit-gtk); log4cplus, ANTLR C++ runtime, valijson, popl, ISA-L, libucl and libxlsxwriter to keep dev-libs small. New `package.use` block for container (docker-credential-helpers keyring, apptainer suid), only packages new to the repository; `@yoicore-desktop` (618, same list) and `@yoicore-reference` (371, same list) still resolve unchanged. The "all of the above" row is re-measured: the sum of the named atoms (1768) and all 76 sets of the table resolved together (4195). Check: close_deps of each set with `--allow-testing` and of the four together (959), `make lint-ebuilds lint-layout lint-dist`, `make test`. |
| 2026-12-21 | Four more sets (sub-agent): `@yoicore-crypto` (688), `@yoicore-data` (640), `@yoicore-web-dev` (412), `@yoicore-fun` (503); +185 packages, 4380 in all (4408 ebuilds). Imports from ~amd64 (no stable version, C45): DuckDB, Polars, GNU Recutils, rqlite, InfluxDB, jaq, jc, mycli, pg_activity, pgxnclient, Plotly, XD3D, GLE (+ clickdc, sqlglot, yaspin); Hurl, websocat, hey, act, gitui, python-lsp-ruff (+ lsprotocol); 26 of the 35 fun atoms (all but xcowsay, usolitaire, xteddy, xfishtank, xdesktopwaves, xmountains, xdaliclock, xlockmore and XaoS). No version pinned. Skipped: swtpm (gnutls[tools,pkcs11]), NCO (netcdf[-dap]), SQLiteStudio (qttools[designer]), MySQL Workbench (libssh[server], and Java), Gitea (acct-user/git[gitea]), watchman (glog[gflags]), USE changes of packages already in the repository; pgModeler (needs a POSTGRES_TARGETS choice); mitmproxy (needs aioquic 1.2, the repository has 1.8); ccls (LLVM <= 21) and include-what-you-use (LLVM 23), C40; H2O (mruby needs Ruby), lolcat (Ruby), Jacksum (Java), KeepSecret (KDE); VeraCrypt (truecrypt-3.0), xsnow, funny-manpages, asr-manpages (freedist), xearth, XFractint (free-noncomm), crafty, hengband, zangband, powder (licences not in @FREE); Heimdal (one Kerberos, MIT krb5 is in the repository); acme.sh, SOPS, nwipe, zuluCrypt, tc-play, pdfcrack (no stable version, not attempted); Zola, xh, mkdocs, Pelican, VisiData, Miller, cbonsai, asciiquarium (not in Gentoo). New `package.use` block for web-dev (uwsgi python), only a package new to the repository; `@yoicore-desktop` (618, same list) and `@yoicore-reference` (371, same list) still resolve unchanged. The "all of the above" row is re-measured: the sum of the named atoms (1895) and all 80 sets of the table resolved together (4380). Check: close_deps of each set (data, web-dev and fun with `--allow-testing`) and of the four together (1002), `make lint-ebuilds lint-layout lint-dist`, `make test`. |
| 2026-12-21 | Four more sets (sub-agent): `@yoicore-fonts-intl` (423), `@yoicore-x11-utils` (391), `@yoicore-gtk-extra` (538), `@yoicore-docs-extra` (670); +145 packages, 4525 in all (4553 ebuilds). Imports from ~amd64 (no stable version, C45): LXGW WenKai; Zim, LXTask, LXInput, LXRandR. No version pinned. FontForge (AR PL fonts) and xfce4-panel with garcon and libxfce4windowing (libraries of the screenshooter, notifyd and dict panel plugins, no Xfce session) are new dependencies. Skipped: GNOME Connections (gtk-vnc[pulseaudio], spice-gtk[vala]), gscan2pdf (imagemagick[perl]), GIMP Help (libxml2[python]), WeasyPrint (pillow[jpeg2k]), rnv (scm[libscm]), USE changes of packages already in the repository; GNOME Logs and GNOME Color Manager (pull systemd); GNOME Power Manager (docbook-sgml-dtd 3.1, a further slot); GNOME Characters, Weather and Sound Recorder (gjs needs LLVM 21, C40, not attempted); Pinta (.NET); Pluma and Atril (MATE); pdftk and trang (Java); Calibre (QtWebEngine), Foliate and Xiphos (webkit-gtk); python-docs (the stable version is 3.9); linuxdoc-tools (SGMLUG), Mikachan, Kochi, Qomolangma (free-noncomm), Bitstream Cyberbit, man-pages-posix, xsnow (freedist), xearth (licences not in @FREE); xcape, xkbset, xdo, xidle, xcalib (no stable version, not attempted); gpick, gcolor3, gsimplecal, tldr, cheat, navi (not in Gentoo). Themes looked at and left for later: embedded tools (avrdude, OpenOCD, picocom, minicom, SDCC, dfu-util are already in `@yoicore-edu` and `@yoicore-elec`), TUI applications (almost all already in other sets), Qt utilities without KDE (too few left outside other sets). New `package.use` block for docs-extra (man-pages-l10n with nine languages), only a package new to the repository; `@yoicore-desktop` (618, same list) and `@yoicore-reference` (371, same list) still resolve unchanged. The "all of the above" row is re-measured: the sum of the named atoms (2021) and all 84 sets of the table resolved together (4526). Check: close_deps of each set and of the four together (895), `make lint-ebuilds lint-layout lint-dist`, `make test`. |
| 2026-12-21 | Four more sets (sub-agent): `@yoicore-pentest` (418), `@yoicore-netsrv` (515), `@yoicore-backup-extra` (504), `@yoicore-games3` (548); +243 packages, 4768 in all (4796 ebuilds). Imports from ~amd64 (no stable version, C45): masscan, Nikto, dnsmap, netdiscover, ike-scan, ssh-audit, dsniff, sslsplit, tcpflow, scalpel, unhide, radamsa, zzuf, honggfuzz, fcrackzip, pdfcrack, hashcat-utils, ophcrack (+ ophcrack-tables), Reaver, mfoc, radare2 (+ netwib); all 35 games3 atoms (+ megaglest-data, t4k-common); Wesnoth 1.18.6 was tried (the newest, 1.19, has no keyword as a development version) and dropped. No version pinned. Skipped: ropper and ROPgadget (capstone[python]), pwntools (capstone[python], unicorn < 2.1.4), rkhunter (lsof[rpc]), Borg and borgmatic (msgpack <= 1.2.1), Déjà Dup (gvfs[fuse]), unar (gcc[objc]), Wesnoth (sdl2-image[webp], sdl2-mixer[vorbis]), Naev (lapack[deprecated]), PySolFC (python[tk], pillow[tk]), Red Eclipse, X-Moto, FreeDroid (sdl2-mixer[vorbis]), TecnoballZ, Tux Typing (sdl-mixer[mikmod]), Rocks'n'Diamonds (sdl2-image[gif]), USE changes of packages already in the repository; Extreme Tux Racer (SFML < 3, a second version); AFL++ (LLVM <= 21, C40); Kismet and BitlBee (Python <= 3.13); exim and OpenSMTPD (Postfix is the MTA), libreswan (one IPsec stack, strongSwan); Volatility 3, pkcrack, RainbowCrack, tarsnap, FreeDink (OAL data), Chickens, Blob Wars, C-Dogs, Enigma, Brain Workshop, Endless Sky, UQM, DevilutionX, Gargoyle, Alien Arena, Sauerbraten, ToME (licences not in @FREE); thc-ipv6, portspoof (live ebuilds only), NSD, coturn, Bareos, rdup, SnapRAID (no stable version), Samba, Hedgewars, 0 A.D. (heavy), not attempted; scanssh, sniffit, ArpON, firewalk, nemesis, MaraDNS, rbldnsd, popa3d, biboumi, ser2net, endlessh, Gerbera, 3proxy, spawn-fcgi, sslh, CivetWeb, Supervisor, tarsync, rzip, afio, xar, mylvmbackup to keep the sets at 35-36 atoms. Themes looked at and left for later: scientific Python extras (Astropy, Dask, Numba, Bokeh, NLTK and most others are not in Gentoo at fd46fd0; SciPy, scikit-learn, statsmodels, lmfit, emcee are already in the repository). New `package.use` blocks for pentest (autogen libopts with Guile 3.0) and games3 (minetest with LuaJIT, C42; megaglest without editor and model viewer, which need xorg-server[xvfb]), only packages new to the repository; `@yoicore-desktop` (618, same list) and `@yoicore-reference` (371, same list) still resolve unchanged. The "all of the above" row is re-measured: the sum of the named atoms (2166) and all 88 sets of the table resolved together (4769). Check: close_deps of each set with `--allow-testing`, then of each set without it and of the four together (915), `make lint-ebuilds lint-layout lint-dist`, `make test`. |
| 2026-12-21 | Four more sets (sub-agent): `@yoicore-fonts-code` (538), `@yoicore-pylibs` (606), `@yoicore-maps` (548), `@yoicore-sdr` (620); +137 packages, 4905 in all (4933 ebuilds). Imports from ~amd64 (no stable version, C45): Hermit, Intel One Mono, JuliaMono, Monoid, Office Code Pro, Termsyn, Go Mono, Inconsolata LGC, ohsnap, MonteCarlo, WezTerm; scikit-image (+ lazy-loader, tifffile), imageio, pyzbar, pyspellchecker, python-vlc; Merkaartor, Viking, FoxtrotGPS, GPX Viewer, gpscorrelate, readosm, GeographicLib, geographiclib, geopy, folium (+ branca), rasterio, affine, pymap3d, xyzservices, s2geometry, GSHHS, gshhs-data, mc2bsbh, gmaptool, OwnTracks Recorder; Gqrx, gqrx-scanner, gr-osmosdr, gr-rds, gr-paint, gr-ieee802154, gr-scopy, Inspectrum, rtl_433, Direwolf, xwxapt, LimeSuite, SigDigger (+ sigutils, suscan, suwidgets), SoapyRemote, osmo-fl2k, horst, crackle (+ liquid-dsp). Several of these were skipped by the earlier radio, GIS and terminal sets for "no stable keyword", before C45 allowed it. Pinned to a `~amd64` version although a stable one exists: PostGIS 3.7.0 (the stable 3.5.7 supports PostgreSQL up to 17, the repository has 18; needed by osm2pgsql) and CHIRP 20260417 (the stable 20240606 supports Python up to 3.12). Skipped: pyqtgraph (numpy < 2.5, the repository has 2.5.4); WeasyPrint (pillow[jpeg2k,truetype]), ReportLab (pillow[truetype]), QGIS and qdmr (qttools[designer]), Universal Radio Hacker (pyqt6[testlib]), NanoVNA-Saver (pyside[tools]), WSJT-X Improved and JS8Call (fftw[fortran]), wavemon (libnl[utils]), USE changes of packages already in the repository; dump1090 (ncurses[tinfo], `@system`); QMapShack and QLog (QtWebEngine); osm-gps-map (libsoup 2.4, a second version); SvxLink (libgpiod 1, the repository has 2); Kismet (Python <= 3.13); MapServer (x11-libs/agg, free-noncomm); font-bh-lucidatypewriter-75dpi (its name ends in "-75dpi", which `close_deps.py` and `import_gentoo.py` read as a version); TQSL, SDRplay, UniFi (licences not in @FREE), CQRLOG (Free Pascal), Ghostty (Zig), GNOME Maps (gjs), JOSM and GpsPrune (Java), not attempted. Themes looked at and left for later: Wayland utilities (Gentoo has few outside `@yoicore-wm` and `@yoicore-advina`), virtualization tools (libguestfs, Xen and Wine are heavy, the rest is small), printing and scanning (about 20 drivers and tools left). New `package.use` blocks for fonts-code (efl with LuaJIT, C42), maps (postgis for PostgreSQL 18) and sdr (gnuradio network, for Gqrx), only packages new to the repository; `@yoicore-desktop` (618, same list) and `@yoicore-reference` (371, same list) still resolve unchanged in each of the four commits. The "all of the above" row is re-measured: the sum of the named atoms (2275) and all 92 sets of the table resolved together (4907). Check: close_deps of each set with `--allow-testing`, then of each set without it in the tree of each commit and of the four together (900), `make lint-ebuilds lint-layout lint-dist`, `make test`. |
| 2026-12-21 | Four more sets (sub-agent): `@yoicore-perl-libs` (596), `@yoicore-laptop` (503), `@yoicore-codecs` (495), `@yoicore-net-clients` (589); +189 packages, 5094 in all (5122 ebuilds). Imports from ~amd64 (no stable version, C45): IBAM, intel-undervolt, throttled, powercap-utils, sispmctl, uhubctl, wluma; libicns; yafc, irssi-xmpp, senpai, Snownews. No version pinned. Skipped: apcupsd (util-linux[tty-helpers], `@system`), RSS Guard (qtmultimedia[gstreamer]), qTox (ffmpeg[webp]), mutt-wizard (neomutt[sasl,notmuch]), netkit-talk (virtual/inetd needs inetutils[inetd]), USE changes of packages already in the repository; NetSurf and libsvgtiny (libdom[xml], not retried); usbguard (catch < 3, a second version of catch); pngtools (docbook-sgml-dtd 3.1) and snarf (autoconf 2.1), further slots; Gajim (socksio needs flit-core < 4, the repository has 4); x86info (Python <= 3.12), pssh, canto-curses and canto-daemon (Python <= 3.13); ClusterSSH (File-Slurp has no stable version); oidc-agent (webkit-gtk); exact-image (x11-libs/agg, free-noncomm); Devel-REPL, Mail-Box and 13 other Perl modules, tpb, hibernate-script, xmbmon, radeontool, idle3-tools, setserial, 26 codec and image libraries and tools (libnsbmp, librosprite, libemf, libeot, aalib, imlib, libxmi, SBC, LDAC, libfreeaptx, libopenaptx, libilbc, bcg729, DUMB, libtimidity, libkate, libquicktime, libdovi, vid.stab, libuninameslist, libpgf, apng2gif, gif2png, pngnq, pngrewrite, sfftobmp), yydecode, pybugz, aget, whatmask, netmask, sitecopy, s4cmd, rdate, netkit-rsh, plowshare and eggdrop to keep the sets at 34-35 atoms; alsa-firmware, bluez-firmware, FAAC (licences not in @FREE), mbpfan, tpacpi-bat, Dillo (live ebuilds only), tp_smapi, acpi_call, bbswitch (kernel modules), surf, Firefox, Thunderbird, Evolution, Geary, Balsa (webkit-gtk or heavy), OneDrive (D), not attempted. Theme left for later: Lua and Tcl libraries (59 packages of dev-lua and dev-tcltk not in the repository). New `package.use` block for laptop (suspend without crypt and lzo, which would need static libraries), only a package new to the repository; `@yoicore-desktop` (618, same list) and `@yoicore-reference` (371, same list) still resolve unchanged in each of the four commits. The "all of the above" row is re-measured: the sum of the named atoms (2414) and all 96 sets of the table resolved together (5096). Check: close_deps of each set with `--allow-testing`, then of each set without it in the tree of each commit and of the four together (924), `make lint-ebuilds lint-layout lint-dist`, `make test`. |
| 2026-12-21 | Four more sets (sub-agent): `@yoicore-spell` (41), `@yoicore-lua-tcl` (377), `@yoicore-text` (445), `@yoicore-pylibs2` (415); +144 packages, 5238 in all (5266 ebuilds). No import from ~amd64 and no version pinned: every atom and dependency has a stable version. New dependencies: libuninum (msort), construct (PyKeePass), requests-file (tldextract), typeguard (inflect), libdiscid (discid), orderly-set and cachebox (DeepDiff). Skipped: flpsed (ghostscript-gpl[X]), ReportLab (pillow[truetype]), pyacoustid (audioread[ffmpeg]), USE changes of packages already in the repository; RNV (scm[libscm], not retried); lua-bit32 (built only for Lua 5.1 and LuaJIT), the lua-resty modules (OpenResty, LuaJIT); rarfile (unrar), scwoop, tkpiechart (jfontain), mpage, aspell-nl (freedist), licences not in @FREE; pdftk, trang, JabRef (Java), calibre, Sigil (QtWebEngine), Foliate, Xiphos (webkit-gtk), Atril (MATE); basexx, binaryheap, fifo, inifile, lpeg-patterns, lua-cjson, lua-http, luaossl, luacov, md5, messagepack, tkpng (no stable version, not needed, C45); German 1901, Interlingua, Setswana and Zulu Hunspell dictionaries, intervaltree, toolz, munch, anyascii, textdistance, structlog, peewee, apsw, Whoosh, ldap3, pyroute2 and jsonpickle to keep the sets at 33-35 atoms; the 83 aspell dictionaries not in the repository, not attempted (a second spell-checking set would duplicate Hunspell's languages). No `package.use` change; `@yoicore-desktop` (618, same list) and `@yoicore-reference` (371, same list) still resolve unchanged in each of the four commits. The "all of the above" row is re-measured: the sum of the named atoms (2551) and all 100 sets of the table resolved together (5240). Check: close_deps of each set with `--allow-testing`, then of each set without it in the tree of each commit and of the four together (638), `make lint-ebuilds lint-layout lint-dist`, `make test`. |
| 2026-12-21 | Four more sets (sub-agent): `@yoicore-aspell` (316), `@yoicore-pylibs3` (357), `@yoicore-clibs` (331), `@yoicore-tree-sitter` (34); +140 packages, 5378 in all (5406 ebuilds). Imports from ~amd64 (no stable version, C45): the Clojure, Erlang, PowerShell, Racket, Unison and XML Tree-sitter grammars. No version pinned. New dependency: CivetWeb (prometheus-cpp). Skipped: aspell-nl (freedist, not in @FREE); Kazakh, Khmer and Albanian Aspell dictionaries (not in Gentoo); tree-sitter-meta (a metapackage of every grammar); python-snappy (+ cramjam, isa-l), aixlog, popl, json11, picojson, crossguid, liblzw, heatshrink, libmowgli and TomsFastMath resolve but were left out to keep the sets at 34-35 atoms; the 47 other Aspell dictionaries, apscheduler, ftfy, segno, smbus2, pystache, kombu, pika and the other Python libraries that are only `~amd64` upstream (C45, not needed), not attempted. New `package.use` block for clibs (civetweb cxx, the C++ interface prometheus-cpp needs), only a package new to the repository; `@yoicore-desktop` (618, same list) and `@yoicore-reference` (371, same list) still resolve unchanged in each of the four commits. The "all of the above" row is re-measured: the sum of the named atoms (2690) and all 104 sets of the table resolved together (5380). Check: close_deps of each set (`--allow-testing` only for tree-sitter), then of each set without it in the tree of each commit and of the four together (476), `make lint-ebuilds lint-layout lint-dist`, `make test`. |
| 2026-12-21 | Four more sets (sub-agent): `@yoicore-x11-misc` (476), `@yoicore-sysadmin` (369), `@yoicore-perl-libs2` (470), `@yoicore-clibs2` (329); +163 packages, 5541 in all (5569 ebuilds). No import from ~amd64 and no version pinned: every atom and dependency has a stable version. New dependencies: gdk-pixbuf-xlib (iDesk), libart_lgpl (wbar); Sys-CPU, Sys-MemInfo, IO-BufferedSelect and the tenshi user and group (sysadmin); 16 Perl modules for perl-libs2 (Class-Accessor-Chained, Class-ErrorHandler, Class-ReturnValue, DateTime-HiRes, Feed-Find, Font-AFM, HTML-Element-Extended, HTML-Formatter, Heap, LWP-Authen-Wsse, Net-Domain-TLD, Text-vFile-asData, URI-Fetch, XML-Filter-BufferText, XML-RSS-LibXML, XML-RegExp); the qmail and fixheadtails eclasses and the Apache-1.0 licence. Skipped: urxvt-perls and urxvt-font-size (rxvt-unicode[perl]), openbox-menu (openbox[imlib]), ttyplot (ncurses[tinfo], `@system`), USE changes of packages already in the repository; xbattbar, xcb, xrootconsole, tmpwatch, passook, ranpwd, sxid, Redis, HTML-Clean, Config-INI, rlog, libtompoly and cvector resolve but were left out to keep the sets at 35 atoms. No `package.use` change; `@yoicore-desktop` (618, same list) and `@yoicore-reference` (371, same list) still resolve unchanged in each of the four commits. The "all of the above" row is re-measured: the sum of the named atoms (2830) and all 108 sets of the table resolved together (5543). Check: close_deps of each set without `--allow-testing`, in the tree of each commit and of the four together (747), `make lint-ebuilds lint-layout lint-dist`, `make test`. |
| 2026-12-21 | Four more sets (sub-agent): `@yoicore-perl-libs3` (409), `@yoicore-pylibs4` (344), `@yoicore-netlibs` (501), `@yoicore-medialibs` (425); +140 packages, 5681 in all (5709 ebuilds). No import from ~amd64 and no version pinned: every atom has a stable version, and no set needed a new dependency; the DUMB-0.9.3 licence (in @FREE) was added for DUMB. Skipped: simpy (python[tk]), libnetconf2 (libssh[server]), USE changes of packages already in the repository; libgrss (libsoup 2.4, a second slot of libsoup); File-MMagic, File-Copy-Link, IO-Interactive, Math-Random, Net-IP-Minimal, Proc-Simple, Set-Scalar, String-Truncate, Term-ReadPassword, Text-Format, Tree-DAG_Node, Unix-Syslog, URI-Find, XML-Dumper, rename, Statistics-Basic, Linux-DesktopFiles, Text-Patch, Sys-SigAction, LockFile-Simple; canonicaljson, colorful, dict2xml, fuzzywuzzy, imaplib2, kaitaistruct, munkres, objgraph, path, pyaes, PyRSS2Gen, python-utils, simpleeval, thrift, whatthepatch, yappi, zxcvbn, YAPF, uvloop; KDSoap, QXmpp, DAQ, libblkmaker, socket_wrapper, courier-authlib; libdovi, libdolbyb, libaacs, libdc1394, SMPEG 2, stimg, fidlib, LibXtract, libsbsms, alsa-oss, gavl, libquicktime, STK and libcdaudio resolve but were left out to keep the sets at 35 atoms. Themes looked at and left for later: games-puzzle, games-board and games-misc (almost every package is only `~amd64` upstream, C45). No `package.use` change; `@yoicore-desktop` (618, same list) and `@yoicore-reference` (371, same list) still resolve unchanged in each of the four commits. The "all of the above" row is re-measured: the sum of the named atoms (2970) and all 112 sets of the table resolved together (5683). Check: close_deps of each set without `--allow-testing`, in the tree of each commit and of the four together (705), `make lint-ebuilds lint-layout lint-dist`, `make test`. |
| 2026-12-21 | Four more sets (sub-agent): `@yoicore-perl-libs4` (357), `@yoicore-pylibs5` (376), `@yoicore-medialibs2` (514), `@yoicore-devutils` (345); +140 packages, 5821 in all (5849 ebuilds). No import from ~amd64 and no version pinned: every atom has a stable version, and no set needed a new dependency; the File-MMagic and CeCILL-2 licences (in @FREE) were added for File-MMagic and OpenFEC. Fifty-three of the atoms were left out of the previous four sets only for their size (KDSoap, QXmpp, DAQ and socket_wrapper were not used: too few network libraries are left for a set). Skipped: ewmh (Python <= 3.13); libopenaptx (the same library as libfreeaptx, already in the repository); ROPgadget (capstone[python]), ccls and include-what-you-use (C40), watchman (glog[gflags]) and flatpak-builder (appstream[compose]), not retried after earlier sets; the Rust and Go tools of dev-util (bindgen, cbindgen, cargo-nextest, fq, tea, gitlab-cli) and yacc (beside byacc), not attempted. Themes looked at and left for later: network libraries (about 12 stable leaves left), sys-fs (3 stable packages left). No `package.use` change; `@yoicore-desktop` (618, same list) and `@yoicore-reference` (371, same list) still resolve unchanged in each of the four commits. The "all of the above" row is re-measured: the sum of the named atoms (3110) and all 116 sets of the table resolved together (5823). Check: close_deps of each set without `--allow-testing`, in the tree of each commit and of the four together (668), `make lint-ebuilds lint-layout lint-dist`, `make test`. |
| 2026-12-21 | Four more sets (sub-agent): `@yoicore-rustgo` (349), `@yoicore-pytest` (370), `@yoicore-pytestlibs` (396), `@yoicore-doctools` (633); +145 packages, 5966 in all (5994 ebuilds). No import from ~amd64 and no version pinned: every atom and dependency has a stable version. Rust crates and Go vendor tarballs come with Gentoo's Manifests, as for zoxide and difftastic; no `make manifest` was needed. New dependencies: scallop (pkgcraft); execnet, gherkin-official, tap-py, testfixtures, vcrpy, wrapt (pytest plugins); hypothesis-gentoo, mando (pytestlibs); mdds, google-i18n-address (doctools). Skipped: bpf-linker (needs a rust-bin slot other than 1.98.1 and rust_sysroots_bpf), rnv (scm[libscm]), flpsed (ghostscript-gpl[X]), USE changes of packages already in the repository or of a new dependency; pdfsandwich (exact-image needs x11-libs/agg, free-noncomm); docbook-sgml-utils (docbook-sgml-dtd 3.1, a further slot); pytest-aiohttp, pytest-flask, pytest-import-check, pytest-jobserver, pytest-reserial, pytest-shell-utilities, pytest-skip-markers, pytest-system-statistics, pytest-tornasync, pytest-trio, minimock, outputcheck, pycotap and stdio-mgr resolve but were left out to keep the sets at 35 atoms; pytest-qt, pytest-jupyter, pytest-django, pytest-testinfra, pytest-twisted and pytest-xvfb (heavy or extra stacks), Incus, upterm, gitlab-runner, Gitea, Zabbix (other sets or services), Consul, Vault and Terraform (BUSL) not attempted. Themes looked at and left for later: Rust and Go tools each alone (about 12 and 20 stable command-line tools left outside the repository, so they share one set), printing (about 10 stable leaves), accessibility (6), virtualization (2 in app-emulation). No `package.use` change; `@yoicore-desktop` (618, same list) and `@yoicore-reference` (371, same list) still resolve unchanged in each of the four commits. The "all of the above" row is re-measured: the sum of the named atoms (3244) and all 120 sets of the table resolved together (5968). Check: close_deps of each set without `--allow-testing`, in the tree of each commit and of the four together (811), `make lint-ebuilds lint-layout lint-dist`, `make test`. |
| 2026-12-21 | Four more sets (sub-agent), picked by cost instead of theme: `@yoicore-sound-extra` (531), `@yoicore-graphics-extra` (644), `@yoicore-sys-extra` (506), `@yoicore-app-extra` (326); +156 packages, 6122 in all (6150 ebuilds). Method: a script read the newest stable amd64 ebuild of every Gentoo package not in the repository (19,450 at fd46fd0, 13,534 not in the repository) and kept the "cheap" ones: licences in @FREE, `python3_14` in PYTHON_COMPAT, LLVM 22 in LLVM_COMPAT, no Java/.NET/systemd/QtWebEngine/webkit-gtk/MATE/KDE Plasma dependency, and every dependency (a text scan of the ebuild with USE-conditional blocks of flags that are off left out) already in the repository or cheap itself; 5030 packages passed (acct-*, sec-policy, sec-keys and virtual/ left out as atoms), 4095 of them with every dependency already in the repository. 205 of them in the sound, graphics and video, system and console application categories were tried with close_deps; 140 make the four sets. No import from ~amd64 and no version pinned; no `package.use` change. New dependencies: pyalsa, libansilove, protobuf (Python), llvm-runtimes/openmp 22.1.8 (MyPaint; the version of LLVM 22, C40), pcsc-perl and 11 acct users and groups; the pngnq, repoze, JOVE, UPX-exception and symlinks licences (in @FREE). Skipped: sidplayfp (libsidplayfp < 3), moc and pianobar (ffmpeg-compat:6 has no stable version), xine-ui (xine-lib needs ffmpeg-compat:6), helvum (LLVM 19-21, C40), nbd and pngtools (docbook-sgml-utils needs docbook-sgml-dtd 3.1, a further slot); flac123 (flac[ogg]), drumstick, kmetronome and vmpk (qttools[designer]), cantata (perl[ithreads]), vcsi (pillow[truetype]), kooha (pipewire[gstreamer]), aegisub (luajit[lua52compat]), usbtop (libpcap[usb]), lcdproc (gd[tiff]), golly (wxGTK[curl]): USE changes of packages already in the repository. rexima, toolame, cdtool, aumix, meterbridge, gozer, quat, crwinfo, duhdraw, pngtoico, conserver, tmpwatch, passook, ranpwd, sxid, verynice, preload, xinetd, collectl, buffer, hfsplusutils, mhddfs, cramfs, genext2fs, cronutils, prll, memwatch, ftop, latencytop, arc, lzma, mscompress, zoo, iat, dumpet, geteltorito, e3, shed, jot, rl, cpipe, linux-logo and cstream resolve but were left out to keep the sets at 35 atoms. The scan does not see USE dependencies on packages already in the repository, version bounds or slots, so about one candidate in ten fails to resolve; its list is kept for later batches. `@yoicore-desktop` (618, same list) and `@yoicore-reference` (371, same list) still resolve unchanged in each of the four commits. The "all of the above" row is re-measured: the sum of the named atoms (3384) and all 124 sets of the table resolved together (6124). Check: close_deps of each set without `--allow-testing`, in the tree of each commit and of the four together (851), `make lint-ebuilds lint-layout lint-dist`, `make test`. |
| 2026-12-21 | Four more sets (sub-agent), picked by cost like batch 16: `@yoicore-sound-extra2` (499), `@yoicore-graphics-extra2` (536), `@yoicore-sys-extra2` (434), `@yoicore-app-extra2` (330); +142 packages, 6264 in all (6292 ebuilds). The 43 atoms batch 16 left out for size come first (5 sound, 5 graphics, 19 system, 14 console applications), the rest from batch 16's scan, re-run on this repository (4859 candidates). No import from ~amd64 and no version pinned; no `package.use` change. New dependencies: the ushare user and group; the photopc licence (in @FREE). Skipped: mplayer (ffmpeg-compat:6 has no stable version) and ttcut (needs mplayer), ttyplot (ncurses[tinfo], an `@system` USE change). volwheel, terminatorx, rip, vlorb, mp3c, sidplay, bristol, gmorgan, horgand, timemachine, synaesthesia, streamtranscoder, oggtst, multimux, gom; blinkentools, blinkenthemes, matroxset, openclipart, propaganda, xditview; ide-smart, pwcrypt, fifo-cronolog, chname, syscriptor, iotools, dnotify, scsiping, tapecat, mpt-status, whdd, treesize, mp3fs, watchpid, wait_on_pid; funzix, gaffitter, dav, curses-hexedit, fe, lpe, ng, emact, color, delay, lsx, mvcase, ondir, race64, timestamp, tpipe, vcp, ddate, datefudge, bfr, calendar, birthday and countrycodes resolve but were left out to keep the sets at 35 atoms (their new dependencies, CDDB, CDDB_get, Gtk2 for Perl, cmt-plugins, libsidplay and blib, were removed with them). The candidate list (4719 left, with these notes) is kept for later batches. `@yoicore-desktop` (618, same list) and `@yoicore-reference` (371, same list) still resolve unchanged in each of the four commits. The "all of the above" row is re-measured: the sum of the named atoms (3524) and all 128 sets of the table resolved together (6266). Check: close_deps of each set without `--allow-testing`, in the tree of each commit and of the four together (705), `make lint-ebuilds lint-layout lint-dist`, `make test`. |
| 2026-12-21 | Six sets (sub-agent), picked by cost like batches 16 and 17 and grouped by category family: `@yoicore-sound-extra3` (527), `@yoicore-x11-extra` (420), `@yoicore-sys-extra3` (426), `@yoicore-app-extra3` (329), `@yoicore-perl-extra` (386), `@yoicore-python-extra` (338); +219 packages, 6483 in all (6511 ebuilds). The 59 atoms batch 17 left out for size come first (15 sound, 6 graphics in `@yoicore-x11-extra`, 15 system, 23 console applications), the rest from batch 17's candidate list. No import from ~amd64 and no version pinned; no `package.use` change. New dependencies: CDDB, CDDB_get, Gtk2 (Perl) and libsidplay (sound), blib (x11), B-Utils, Carp-Assert, Class-ISA and Math-Derivative (Perl); the APSL-2 (diskdev_cmds) and Emacs (ng, emact) licences (in @FREE). Skipped for blockers, which the resolution of one set does not show: xbacklight (blocked by acpilight), exfat-utils (blocked by exfatprogs) and timestamp (blocks moreutils of `@yoicore-cli3`). gst-plugins-lame, gst-plugins-twolame, gst-plugins-wavpack, gst-plugins-speex, gstreamripper, darksnow, cvoicecontrol, tudor-volumed, erec, rcenter; bbdate, bbrun, bbtime, chgres, gbase, xcb, xsri, xkbd; analog, logsentry, superadduser, petrovich, killproc, minicoredumper, daemontools, ctmg, ucspi-unix; pdv, tarsync, vimball, ccsh, quoter, bogosort, htag, pep, wscr, tmux-mem-cpu-load, terminal-colors, supercat, plod; Business-Hours, CGI-FastTemplate, Chatbot-Eliza, Color-Library, Crypt-SmbHash, Data-Random, Date-ICal, Stat-lsMode, XML-Mini, meta, Boulder; tempora, routes, clint, cookies, forbiddenfruit, iocapture, statsd and chainstream resolve but were left out to keep the sets at 35 atoms (their new dependencies, bglibs, jaraco-collections and repoze-lru, were removed with them). The candidate list (4500 left, re-scanned, with these notes) is kept for later batches. `@yoicore-desktop` (618, same list) and `@yoicore-reference` (371, same list) still resolve unchanged in each of the six commits. The "all of the above" row is re-measured: the sum of the named atoms (3734) and all 134 sets of the table resolved together (6485). Check: close_deps of each set without `--allow-testing`, in the tree of each commit and of the six together (813), `make lint-ebuilds lint-layout lint-dist`, `make test`. |
| 2026-12-21 | Six more sets (sub-agent), picked by cost like batches 16 to 18 and grouped by category family: `@yoicore-sound-extra4` (528), `@yoicore-x11-extra2` (490), `@yoicore-sys-extra4` (538), `@yoicore-app-extra4` (509), `@yoicore-perl-extra2` (327), `@yoicore-python-extra2` (341); +216 packages, 6699 in all (6727 ebuilds). The 59 atoms batch 18 left out for size come first (10 sound, 8 X11, 9 system, 13 console applications, 11 Perl, 8 Python), the rest from batch 18's candidate list. No import from ~amd64 and no version pinned; no `package.use` change. New dependencies: gst-plugins-ugly and the gnump3d user and group (sound), bglibs (system), jaraco-collections and repoze-lru (Python); the x11-plugins category; the tcp_wrappers_license licence (in @FREE). Blockers were checked both ways against the whole repository for every new package (the Gentoo ebuilds' `!` atoms): pwsafe (blocks passwordsafe), ersatz-emacs (blocked by ee), delta (blocked by git-delta), grip (blocks app-text/grip) and netkit-base (blocks inetutils) were left out; gst-plugins-good's `!<gst-plugins-ugly-1.22.3` does not apply to 1.26.11. Skipped: gst-plugins-sidplay (libsidplay:1 would be a second slot of libsidplay), apcupsd (util-linux[tty-helpers]) and unscd (glibc[nscd]), USE changes of packages already in the repository. wmnet, wmpager, wmtimer, wmwifi; usermode-utilities, vzquota; ckermit, conmux, digitemp, rioutil, transfolio, bottlerocket, multicd, quickcrypt, xor-analyze; Audio-Wav, Audio-FLAC-Header, Array-Window, Class-Member, DelimMatch, Text-German, Unix-Getrusage; zope-deprecation, unpaddedbase64, yapsy, verboselogs, terminaltables3, speg, seedir, rply and random2 resolve but were left out to keep the sets at 35 atoms (none needs a new dependency). The candidate list (4286 left, re-scanned, with these notes) is kept for later batches. `@yoicore-desktop` (618, same list) and `@yoicore-reference` (371, same list) still resolve unchanged in each of the six commits. The "all of the above" row is re-measured: the sum of the named atoms (3944) and all 140 sets of the table resolved together (6700). Check: close_deps of each set without `--allow-testing`, in the tree of each commit and of the six together (915), `make lint-ebuilds lint-layout lint-dist`, `make test`. |
| 2026-12-21 | Six more sets (sub-agent), picked by cost like batches 16 to 19 and grouped by category family: `@yoicore-x11-extra3` (473), `@yoicore-sys-extra5` (467), `@yoicore-app-extra5` (579), `@yoicore-perl-extra3` (368), `@yoicore-python-extra3` (345) and a new family, `@yoicore-net-extra2` (415); +211 packages, 6910 in all (6938 ebuilds). The 31 atoms batch 19 left out for size come first (4 X11, 2 system, 9 console applications, 7 Perl, 9 Python), the rest from batch 19's candidate list. No import from ~amd64 and no version pinned; no `package.use` change. New dependency: libdockapp (dockapps); the xboing licence (in @FREE). Blockers were checked both ways against the whole repository for every new package: cdbkup (blocks cdcat) and anacron (blocked by cronie) were left out. Skipped: rkhunter (lsof[rpc]), flpsed (ghostscript-gpl[X]) and simpy (python[tk]), USE changes of packages already in the repository; bashdb (bash:5.1 would be a second slot of bash); socksio (flit-core < 4, the repository has 4); lcd4linux (needs an LCD_DEVICES choice). wmcoincoin, wmmp, wmpasman, fluxter; ulogd, uid_wrapper, nss_wrapper; mepl, mouseremote, tdfsb; Lingua-PT-Stemmer, Lingua-Stem-It, Lingua-Stem-Ru, Math-VecStat, Regexp-Shellish, Sort-Tree, Tie-Sub, X500-DN, capitalization; minimock, outputcheck, picobox, portend, priority, pyasyncore, pycotap; ftester, gwhois, bwbar, bwping, poink, nstats, upnpscan, zniper and iprange resolve but were left out to keep the sets at 35 atoms (their new dependencies, the ulogd user and group, Net-RawIP, Net-PcapUtils and Net-LibIDN, were removed with them). The candidate list (4075 left, re-scanned, with these notes) is kept for later batches. `@yoicore-desktop` (618, same list) and `@yoicore-reference` (371, same list) still resolve unchanged in each of the six commits. The "all of the above" row is re-measured: the sum of the named atoms (4154) and all 146 sets of the table resolved together (6911). Check: close_deps of each set without `--allow-testing`, in the tree of each commit and of the six together (865), `make lint-ebuilds lint-layout lint-dist`, `make test`. |
