<p align="center">
  <img src="branding/yoicore-icon.png" alt="yoiCore logo: the Eye of Ra" width="160">
</p>

# yoiCore-linux

yoiCore-linux is a general-purpose desktop Linux distribution for x86_64,
installed from **binary packages**. It is a **personal prototype** made by
one maintainer.

- Built from source with the method of **Linux From Scratch**, not from another
  distribution's binaries.
- Its own package manager, **`yoi`**, written in Rust: every package comes ready
  made, nothing is compiled on your computer.
- **Clang/LLVM 22** as the default compiler (GCC where a package needs it),
  glibc, **OpenRC**, no systemd.
- Default desktop: **KDE Plasma**. advina, the maintainer's own desktop, and 44 others are in the installer.

Whose work it uses, and under which licences, is in
[Licences and credits](https://yoicore.pages.dev/wiki#credits).

## Status

State of 2026-12-30.

| Area | State |
|---|---|
| Live ISO | published; boot-tested in QEMU with BIOS and UEFI |
| Installation | tested in QEMU/KVM on btrfs and ext4: BIOS and UEFI, and UEFI with advina |
| Packages | more than 21,000 binary packages published, all signed |
| advina | installed and its login service started in a test; the session itself is not checked automatically |
| Other desktops | The installer offers 46 desktops and window managers and installs each with its login screen. Each was logged into in a virtual machine, except the newest changes (see the [roadmap](docs/roadmap.md)), and few on a real computer |
| `yoi` | package manager in Rust ([`yoi2/`](yoi2)), binary packages only. On the ISO since `iso-20261225` |

Know this before you try it:

- **Signed since `iso-20261225`:** the ISO, all binary packages, the package
  lists and the recipes. Older ISOs, and the systems they install, rely on HTTPS
  and SHA-256 checksums only.
- **Systems installed from `iso-20261223` or older** cannot be
  updated: keep your files and install from a newer ISO.
- The installer **erases a whole disk**, or, with an ISO made after 2026-12-29, uses
  its free space [beside Windows](docs/user-guide.md#beside-windows) (not tested with
  a real Windows). It can encrypt its part. It has no RAID.
- It has been tested in virtual machines, not on a range of real computers.
  Use a virtual machine or a spare computer.

## Try it

Requirements: a 64-bit x86 processor with x86-64-v2, that is SSE4.2 (all since
about 2013, many since 2009), 2 GB of RAM (4 GB for a desktop), a 16 GiB disk or
larger, and an Internet connection for the desktop: a cable, or
[Wi-Fi from the installer's menu](docs/user-guide.md#wi-fi-during-the-installation).

1. Download `yoicore-<date>-x86_64.iso` and `SHA256SUMS` from the
   [latest release](https://github.com/knsumed/yoicore-linux/releases/latest)
   (also at <https://yoicore.pages.dev>) into one directory, and check them:

   ```sh
   sha256sum --check SHA256SUMS
   ```

   To check the signature too: [install page](https://yoicore.pages.dev/install), step 1.

2. Boot it in QEMU:

   ```sh
   qemu-img create -f qcow2 yoicore.qcow2 30G
   qemu-system-x86_64 -machine q35 -accel kvm -cpu host -smp 4 -m 4G \
     -drive file=yoicore.qcow2,if=virtio,format=qcow2 -vga virtio \
     -nic user,model=virtio-net-pci \
     -cdrom yoicore-<date>-x86_64.iso -boot d
   ```

   or write it to a USB stick of 4 GB or more (this erases the stick):

   ```sh
   sudo dd if=yoicore-<date>-x86_64.iso of=/dev/sdX bs=4M conv=fsync status=progress
   ```

3. The installer starts by itself. Then install programs:

   ```sh
   yoi search editor
   sudo yoi install app-editors/nano
   ```

The [user guide](docs/user-guide.md) covers the installation, packages
(with a pacman table), desktops, drivers, updates and troubleshooting.

## Documentation

| Document | Content |
|---|---|
| [User guide](docs/user-guide.md) | install and use the system |
| [Architecture](docs/architecture.md) | how it is built, and every decision |
| [Roadmap](docs/roadmap.md) | milestones, package sets, changelog with test results |
| [Test plan](docs/test-plan.md) | what is tested and how |
| [Publishing](docs/publishing.md), [signing](docs/signing.md) | releases, binary packages, keys |

## Development

```sh
make test    # unit tests of yoi, the installer and the tools
make lint    # shell scripts, ebuilds, repository layout, source archive
```

## License

The distribution's own code (scripts, tools, configuration) is licensed
under the [GNU GPL, version 2](LICENSE). Packages keep their upstream
licenses. The artwork is CC BY-SA 4.0.
