# yoiCore-linux — Test Plan

| | |
|---|---|
| Status | **Draft v0.1** |
| Companion documents | [`architecture.md`](architecture.md) §14, [`roadmap.md`](roadmap.md) |

## 1. Test levels

| Level | Where it runs | Needs root / KVM | Tools | Run by |
|---|---|---|---|---|
| L1 Unit | any Linux host, CI | no | pytest | `make test` |
| L2 Static | any Linux host, CI | no | shellcheck, `bash -n`, pkgcheck (when available) | `make lint` |
| L3 Chroot integration | `build` VM | root | pytest + real Portage in a stage3 chroot | `tests/integration/run.sh` |
| L4 VM end-to-end | host with QEMU (+KVM recommended) | KVM | bash + QEMU serial console | `tests/vm/e2e-*.sh` |

**Status flags.** Every test below carries one:

- **[auto]**: automated and run in this repository today;
- **[script]**: script exists but has only been checked statically
  (syntax/lint), not run end-to-end;
- **[planned]**: not written yet.

---

## 2. L1 — Unit tests

### 2.1 `yoi`

| ID | What | Status |
|---|---|---|
| U-YOI | `yoi2/tests/cli.rs` runs every command on a made-up system and package server (`cargo test`); the parts have unit tests in `yoi2/src` | [auto] |

### 2.2 Installer

| ID | What | Status |
|---|---|---|
| U-INS-1 | Answers file (TOML) → `InstallPlan`; missing or invalid fields rejected with a clear message | [auto] |
| U-INS-2 | Partition layout: GPT with `bios_grub` + ESP + root; partition naming for `sdX`, `vdX`, `nvmeXnY` | [auto] |
| U-INS-3 | Filesystem choice: only `ext4` and `btrfs` accepted | [auto] |
| U-INS-4 | Bootloader: UEFI vs BIOS commands chosen from firmware mode | [auto] |
| U-INS-5 | User creation: wheel group, sudoers drop-in content, root locked by default | [auto] |
| U-INS-6 | Executor in dry-run produces the full ordered command list without touching disks | [auto] |
| U-INS-7 | No command is produced before the plan is confirmed | [auto] |
| U-INS-11 | Manual partitioning (C156): only the chosen partitions are formatted, refusals, MBR, BIOS, the menus; on a loop device the others keep their bytes (`test_manual.py`, needs root). In a VM: case `manual` of `install-test` | [auto] |
| U-INS-10 | Beside Windows (C108): free regions, refusals; on a loop device with 512 and 4096-byte sectors, the partitions kept have the same bytes and table lines after the installation's disk steps and after a failure (`test_free_space.py`, needs root) | [auto] |

### 2.3 Pipeline and tools

| ID | What | Status |
|---|---|---|
| U-PIPE-1 | `measure_report.py` summarises a recorded measurement CSV | [auto] |
| U-PIPE-2 | `gpkg_verify.py`: a GPKG signed with a throwaway key is valid; a flipped byte in `image`/`metadata`, a missing member, a missing `.sig`, no Manifest, a wrong key and a wrong `--signer` are each rejected with exit 1; no package → exit 2 | [auto] |
| U-PIPE-5 | `publish-recipes.sh` publishes one commit with the cache, reuses the previous cache, does nothing when nothing changed, signs again when the key is new or replaced | [auto] |
| U-TOOL-1 | `import_gentoo.py`: eclass `KEYWORDS` rewritten to `amd64`; license names parsed (PMS name syntax, nested groups); licenses copied (also those set by eclasses, e.g. qt6-build's FDL-1.3), missing ones reported; overlay imports with `--master` | [auto] |
| U-TOOL-2 | `repro_check.py` compares two builds | [auto] |
| U-TOOL-3 | `close_deps.py`: a circular dependency counts as resolved only when stage0 (`bootstrap/portage/stage0-provided.tsv`) provides one of its members and Portage asks for no USE change and reports no slot conflict (`go` needing `go`, a `USE changes are necessary` report and two versions of one slot are not resolved) | [auto] |
| U-TOOL-4 | `import_gentoo.py` replaces only versions of the imported package in `IMPORTS` (importing `x11-libs/xcb-util` keeps `xcb-util-wm`); `check_imports.py` (run by `make lint-layout`): every ebuild not written by yoiCore has an `IMPORTS` line and every line names an existing ebuild; a version that is not stable on amd64 upstream gets the 4th column `testing` (C45) | [auto] |

---

## 3. L2 — Static checks

| ID | What | Status |
|---|---|---|
| S-1 | `shellcheck` on every `*.sh` under `bootstrap/`, `pipeline/`, `tests/vm/` | [auto] |
| S-2 | `bash -n` on every ebuild and eclass in `repo/yoicore` | [auto] |
| S-3 | Repository layout: `metadata/layout.conf`, `profiles/repo_name`, `profiles/profiles.desc` present and consistent | [auto] |
| S-4 | `make pkgcheck` (`tools/pkgcheck-gate.sh`): 0 errors outside the two counted classes of C32 | [auto] when pkgcheck is installed; last run 2026-12-18: 0 blocking, 435 NonsolvableDepsInStable + 64 PkgMetadataXmlInvalidPkgRef counted |

---

## 4. L3 — Chroot integration (build VM)

| ID | What | Status |
|---|---|---|
| I-1 | In a stage3 chroot: `yoi search nano`, `yoi install --yes app-editors/nano`, `yoi remove --yes app-editors/nano` | [planned] (J3) |
| I-2 | `yoi update --pretend` exits 0 on a freshly synced tree | [planned] (J3) |
| I-3 | Fallback ladder on the test package `yoicore-test/fail-on-v3` | [planned] (J3). The package exists and is masked; checked with real Portage (`ebuild … compile`): dies with `-march=x86-64-v3`, builds with `-march=x86-64` |
| I-4 | `emaint sync` refuses a `recipes` commit that is unsigned or signed by another key, and leaves the tree as it was | run by hand on the unpacked ISO system with a throwaway key, 2026-12-23: PASS |
| I-5 | `emerge --getbinpkg` rejects a binpkg whose signature is corrupted | [planned] (J2) |
| I-6 | Portage (`binpkg-signing`, S-pkg test subkey, verify keyring from `pipeline/keys/init-verify-keyring.sh`) builds a signed GPKG of `fail-on-v3`; `gpkg_verify.py` accepts it and rejects tampered copies | run by hand on the development host, 2026-12-18: PASS (no chroot needed) |

---

## 5. L4 — VM end-to-end (mandatory tests)

### E2E-1: LFS bootstrap in a 60 GB QEMU VM

| | |
|---|---|
| Script | `tests/vm/e2e-bootstrap.sh` — phases sync, prereq, check **run** in the real 60 GB build VM (TCG); stage0, stage3 [script] |
| Setup | `tests/vm/create-build-vm.sh`: 60 GB qcow2, thin, `discard=unmap`, 4 vCPU, 8 GB RAM |
| Steps | 1. `bootstrap/check-host.sh` 2. `bootstrap/build-stage0.sh` 3. `bootstrap/stage0-to-stage3.sh` 4. `pipeline/measure.sh` running throughout (pidfile in the guest) |
| Pass | stage3 tarball exists; exit 0; peak guest usage ≤ 54 GB; qcow2 "disk size" ≤ 60 GB |
| Output | `measure/<run>.csv`, `bootstrap/logs/`, footprint summary pasted into roadmap §3 |
| Duration | 10–20 h *(est., 4 vCPU)*; resumable per LFS step (stamp files) |

### E2E-2: Automated installation

| | |
|---|---|
| Script | `tests/vm/e2e-install.sh` — **run** with the published `iso-20261224` in the CI (`install-test.yml`): ext4 with UEFI and BIOS without a desktop, UEFI with advina: PASS. btrfs with BIOS and UEFI (cases `rollback` and `encrypted`): an update, a system broken on purpose (no modules, no initramfs), the earlier version started from GRUB, `yoi rollback`, restart. `iso-20261229` of 30 December, `install-test` 52644104595, all eight cases: also `--windows` (case `windows`), beside a stand-in for Windows: its partitions identical afterwards, it starts from GRUB's menu; the same way back with the helper of the welcome program (`check` lists the version, `rollback N`, `check` answers `waiting` until the restart, old system and user's files after it); on ext4 `check` answers no versions and no error |
| Setup | `install` VM, 20 GB thin qcow2, booted from the ISO, serial console on a socket |
| Matrix | {ext4, btrfs} × {BIOS (SeaBIOS), UEFI (OVMF)} = 4 runs |
| Steps | boot ISO → `yoi-installer --answers … --yes` (answers passed through QEMU fw_cfg `opt/yoicore/answers`, result `YOICORE-INSTALL: OK` on ttyS0) → poweroff → boot from disk → checks over SSH with a throwaway key |
| Pass | serial console shows `login:` within 180 s; `sudo -l -U tester` lists `(ALL : ALL) ALL`; `passwd -S root` shows `L` |

### E2E-3: Reference set via `yoi` (removed)

| | |
|---|---|
| Script | removed with `--source` (C101); `binhost_deps.py`, `smoke_test.py` and E2E-5 cover it |

### E2E-4: Desktop sessions

| | |
|---|---|
| Script | `tests/vm/desktop-test.sh DESKTOP ISO` (`desktop-test.yml`), **run**: 14 desktops, KDE Plasma included, open a session and a terminal |
| Steps | install the ISO → install the desktop from the public binhost → start its session through greetd → open a terminal → screenshots |
| Pass | the same compositor or X session still runs, the terminal is open, no screenshot is empty |
| Login screens | `desktop-test.sh --login DESKTOP ISO` (`desktop-test.yml`, input `login`) [script]: the installer installs the desktop → reboot → type the password at GDM, SDDM, LightDM, tuigreet or advina's login screen. `start.log` has the seconds from the kernel's start to the login screen, which must start before network, Bluetooth and printers; these must then be up without any help |
| Flatpak | `FLATPAK=1 VM_DISK=60G desktop-test.sh --login DESKTOP ISO` (`desktop-test.yml`, inputs `login` and `flatpak`) [script]: the user installs nine programs from Flathub without a password and opens each as the menu does; file picker, notification, sound socket, `flatpak --user`, uninstall; since 30 December (KDE Plasma, `desktop-test` 52645672213: PASS) the window of the welcome program installs a program without a password, then updates one put back to its version before (`flatpak-window.log`). The windows are on `app-*.png`: look at them. Not tested: signing in, games, a real graphics card |
| Pass | the desktop runs as the user in the active session of seat0, still the same process after 40 s, no screenshot is empty |

### E2E-5: Use of an installed system

| | |
|---|---|
| Script | `tests/vm/system-test.sh ISO` (`install-test.yml`, test `system`) [script] |
| Setup | the ISO installed with `keymap = "fr"` (ext4, BIOS), Internet in the guest |
| Output | one line per case in `results.txt`: PASS, FAIL or SKIP; a SKIP is not a PASS |

| Case | What is done | Pass |
|---|---|---|
| keyboard | QEMU presses physical keys on tty1: name, password with "-" (key 6 in French), then a command with a, q, z, w, m, "-" and 1 | the command ran as typed in French; `00-keyboard.conf` and `02keyboard` say "fr" |
| settings | read the kernel settings; look for `emerge` and the recipes | the values of `60-yoicore.conf`, preemption `full` (C102); nothing of Portage in `PATH` (C101) |
| packages | `yoi install` of tree, htop and figlet, run them, `yoi remove`; `yoi install no-such-program` | programs run, then are gone; the unknown name gives exit 3 and "no package named …" |
| signatures | `tests/vm/signature-check.sh` in the guest, with `yoi`: a package list and a downloaded package with one changed byte, then the published ones | the changed ones are refused, the published ones accepted. SKIP when `/etc/portage/make.conf/50-unsigned.conf` exists |
| update | `yoi update`, then power off and boot | login prompt and SSH after the boot |
| repair | a file of `tree` deleted, one of `lua:5.4` changed, then `yoi-welcome-helper repair packages`; again with a damaged package that no binhost has | the files are back, exit 0, `world` unchanged; then exit 1 and "still damaged" with that package only |

### E2E-6: ISO file

`tests/vm/verify-iso.sh DIR`, run by both workflows before every test
[script]: the ISO is listed in `SHA256SUMS` and matches; when
`SHA256SUMS.asc` exists, it is a good signature of the key in
`repo/yoicore/sec-keys/openpgp-keys-yoicore/files/`; without it the signature
is a SKIP.

### Harness self-test

| ID | What | Status |
|---|---|---|
| H-1 | `tests/vm/selftest/make-fake-iso.sh`: a stand-in ISO (any kernel + busybox) with the live ISO's contract (label YOICORE, serial `login:`, fw_cfg answers → `YOICORE-INSTALL:`) | [auto] (`make selftest`) |
| H-2 | `tests/vm/boot-iso.sh` boots it with SeaBIOS and OVMF | [auto] |
| H-3 | `e2e-install.sh --install-only`: 4/4 PASS on the good image, FAIL (rc=1) on the `fail` image | [auto] |
| H-4 | Live ISO boot menu: an ISO made with `make-iso.sh`'s GRUB lines (`branding/grub/grub-live.cfg` + theme, no kernel) boots in QEMU (BIOS); screendump shows the yoiCore theme, the `-serial file:` log holds both entries and the countdown | [manual] 2026-12-18 PASS; UEFI and real hardware not run |

---

## 6. What was run, and what remains untested (2026-12-24)

Run on real builds:

- The bootstrap and the package builds, in the CI; the resulting ISO boots
  with BIOS and UEFI.
- `iso-20261224` installed in a VM in the CI: UEFI and BIOS without a desktop,
  UEFI with advina.
- 14 desktops, KDE Plasma included, opened a session and a terminal in a VM.

Not tested yet:

- **Real hardware**: nothing was run on a real PC (checklist: §8).
- **Signatures on an installed system**: no signed ISO exists yet, so the
  case `signatures` of E2E-5 and the signature part of E2E-6 report SKIP.
- The other cases of E2E-5: written, no CI run yet.
- Installation on a disk that holds another
  system, on NVMe or SATA (the VMs use a virtio disk).
- E2E-3 (the whole reference set through `yoi`).
- In a VM the desktops use a virtual graphics card: no AMD, Intel or NVIDIA
  driver was tried.

## 7. How to run

```sh
make test      # L1: pytest for yoi and installer
make lint      # L2: shellcheck, bash -n on ebuilds, repository layout
make pkgcheck  # S-4 / J2.3 gate (needs pkgcheck and bash >= 5.3 in PATH)
make check     # both
make selftest KERNEL=... FW_CFG_KO=...   # harness self-test (QEMU)
tests/vm/verify-iso.sh DIR               # E2E-6: DIR holds the ISO and SHA256SUMS
tests/vm/system-test.sh ISO              # E2E-5 (KVM, Internet)
```

On GitHub: Actions → `install-test` → Run workflow. `tests` is a JSON list of
`bios`, `uefi`, `encrypted`, `rollback`, `windows`, `manual`, `wifi`, `advina`, `system`; `tag` is the release (empty: the newest ISO).

## 8. Checklist for a real PC

For anyone with a spare PC; about one hour. **The installation erases the
whole disk you choose**: use a PC without data you need, or unplug its other
disks. yoiCore does not support Secure Boot: turn it off in the firmware setup.

1. Download the ISO and `SHA256SUMS` from the latest release, into the same
   folder. Check them: `sha256sum --check SHA256SUMS` must say `OK`.
2. Write the ISO to a USB stick (it is erased), for example with balenaEtcher,
   or with Rufus in "DD" mode. Start the PC from the stick (boot menu: often
   F12, F9 or Esc).
3. Install with the desktop you want, restart without the stick, log in.
4. Go through the table. Write OK, "does not work" or "not tried" for each line.

| # | Try this | It works when |
|---|---|---|
| 1 | Start from the USB stick | the installer appears |
| 2 | Restart after the installation | the login screen or prompt appears |
| 3 | Type your password with the keyboard layout you chose | you are logged in |
| 4 | Graphics: move windows, play a video, plug in a second screen | right resolution, no flicker or freeze |
| 5 | Wi-Fi: connect, then open a web page; then with a network cable | the page opens |
| 6 | Sound: loudspeakers, headphones, microphone | you hear it; the recording is audible |
| 7 | Brightness keys and volume keys | brightness and volume change |
| 8 | Suspend (close the lid or use the menu), wait 1 minute, wake up | screen, Wi-Fi and sound come back |
| 9 | USB: a mouse, then a stick in every port | each is recognised, files can be copied |
| 10 | Touchpad, webcam, Bluetooth, if there are any | they respond |
| 11 | `sudo yoi update`, then restart | no error; the PC starts again |

What to report (an issue on GitHub):

- the name of the ISO file, and the brand and model of the PC;
- UEFI or BIOS: `ls /sys/firmware/efi` lists files on UEFI;
- the desktop you installed, and the table with your answers;
- for each line that does not work: what you did, what you saw (a photo of the
  screen is fine), and whether it happens every time;
- the output of these commands, as files:

```sh
lspci -k > pci.txt                          # devices and their drivers
sudo dmesg > dmesg.txt                      # messages of the kernel
sudo tail -n 300 /var/log/messages > messages.txt
```

Read the files before you send them: they can hold the names of your networks
and the serial numbers of your devices. Never send a password.

