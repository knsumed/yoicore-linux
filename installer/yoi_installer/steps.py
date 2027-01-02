# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
"""Turn a validated InstallPlan into an ordered list of steps (pure function).

Nothing here touches the system: the executor runs the steps, or prints them
with --dry-run (test plan U-INS-6).
"""

from __future__ import annotations

import re
from dataclasses import dataclass, field
from pathlib import Path

from yoi_installer import disks
from yoi_installer.plan import DESKTOPS, InstallPlan


@dataclass(frozen=True)
class Step:
    """One action.  kind: run | write | fstab."""

    title: str
    kind: str
    argv: tuple[str, ...] = ()
    stdin: str | None = None
    secret: bool = False             # never log stdin
    cwd: str | None = None
    path: str | None = None          # for write / fstab
    content: str | None = None       # for write
    mode: int = 0o644
    append: bool = False             # for write: append instead of replace
    tries: int = 1                   # downloads: Wi-Fi may drop for a moment
    network_wait: int = 600          # seconds at most, before another try
    beside: tuple[str, ...] = ()     # a command that runs meanwhile, ends with it, and may fail
    fstab: tuple[tuple[str, str, str, str, int], ...] = field(default=())


def run(title, *argv, stdin=None, secret=False, cwd=None, tries=1, network_wait=600, beside=()) -> Step:
    return Step(title, "run", tuple(str(a) for a in argv), stdin, secret, cwd, tries=tries,
                network_wait=network_wait, beside=tuple(str(a) for a in beside))


def write(title, path: Path, content: str, mode=0o644, append=False) -> Step:
    return Step(title, "write", path=str(path), content=content, mode=mode, append=append)


# Console keymap -> (X keyboard layout, variant)
XKB = {"us": ("us", ""), "uk": ("gb", ""), "fr": ("fr", ""), "fr-latin9": ("fr", ""),
       "be-latin1": ("be", ""), "cf": ("ca", ""), "fr_CH": ("ch", "fr"), "de": ("de", ""),
       "es": ("es", ""), "it": ("it", ""), "br-abnt2": ("br", ""), "jp106": ("jp", ""),
       "fr-bepo": ("fr", "bepo"), "us-acentos": ("us", "intl"), "dvorak": ("us", "dvorak"),
       "de_CH-latin1": ("ch", ""), "pt-latin1": ("pt", ""), "la-latin1": ("latam", ""),
       "nl": ("nl", ""), "dk-latin1": ("dk", ""), "no-latin1": ("no", ""), "sv-latin1": ("se", ""),
       "fi": ("fi", ""), "pl2": ("pl", ""), "cz": ("cz", ""), "sk-qwertz": ("sk", ""),
       "hu": ("hu", ""), "ro": ("ro", ""), "croat": ("hr", ""), "slovene": ("si", ""),
       "trq": ("tr", "")}


def xkb_steps(plan, t):
    """The same layout for X11, for the compositors that read libxkbcommon's defaults, and for
    GNOME, Cinnamon and Plasma, which keep their own.  The files wait for the desktop: its
    installation compiles the schemas."""
    if plan.keymap not in XKB:  # an answers file may name any console keymap
        return []
    layout, variant = XKB[plan.keymap]
    return [
        write("Set X11 layout", t / "etc/X11/xorg.conf.d/00-keyboard.conf",
              'Section "InputClass"\n\tIdentifier "keyboard"\n\tMatchIsKeyboard "on"\n'
              f'\tOption "XkbLayout" "{layout}"\n\tOption "XkbVariant" "{variant}"\nEndSection\n'),
        write("Set Wayland layout", t / "etc/env.d/02keyboard",
              f'XKB_DEFAULT_LAYOUT="{layout}"\nXKB_DEFAULT_VARIANT="{variant}"\n'),
        *(write(f"Set the layout of {name}",
                t / f"usr/share/glib-2.0/schemas/90_yoicore-{name.lower()}.gschema.override",
                f"[org.{name.lower()}.desktop.input-sources]\n"
                f"sources=[('xkb','{layout}{'+' + variant if variant else ''}')]\n")
          for name in ("GNOME", "Cinnamon")),  # two files: a missing schema voids its whole file
        write("Set the layout of Plasma", t / "etc/xdg/kxkbrc",
              f"[Layout]\nLayoutList={layout}\nVariantList={variant}\nUse=true\n"),
    ]


def chroot(plan: InstallPlan, title, *argv, stdin=None, secret=False, tries=1) -> Step:
    return run(title, "chroot", plan.target, *argv, stdin=stdin, secret=secret, tries=tries)


def build_steps(plan: InstallPlan) -> list[Step]:
    plan.validate()
    t = plan.target
    encrypted = plan.encryption_password is not None
    own_boot = plan.own_boot
    m = plan.manual
    uses = m.uses if m else {}
    kept = m.keep if m else frozenset()
    if m:
        esp, boot, partition = (uses.get(x) for x in ("/boot/efi", "/boot", "/"))
    elif plan.free:
        esp, boot, partition = (f"/dev/disk/by-partuuid/{u}" for u in plan.part_uuids)
    else:
        esp, boot = disks.partition(plan.disk, 2), disks.partition(plan.disk, 3)
        partition = disks.partition(plan.disk, 4 if own_boot else 3)
    root = partition
    if encrypted:
        root = CRYPT
    steps: list[Step] = []

    # --- 0. what can fail before anything is erased -----------------------------
    if plan.desktop != "none":
        steps.append(run("Check that the packages can be downloaded", "yoi", "refresh", tries=3,
                         network_wait=0))
    rootfs = Path(plan.rootfs)
    # Unsigned builds (no maintainer key, make-iso.sh) have no SHA256SUMS.asc.
    if (rootfs.parent / "SHA256SUMS.asc").exists():
        # The live system's own keyring: root has none.  The clock of an old computer may be
        # before the date of the key, which gpg refuses.
        steps.append(run("Verify signature of the system image", "gpg", "--homedir",
                         "/etc/yoi/gnupg", "--batch", "--ignore-time-conflict", "--verify",
                         "SHA256SUMS.asc", "SHA256SUMS", cwd=str(rootfs.parent)))
    steps.append(run("Verify checksum of the system image", "sha256sum", "--check", "--ignore-missing",
                     "SHA256SUMS", cwd=str(rootfs.parent)))

    subvolumes = {name: where for name, where in SUBVOLUMES.items() if where not in uses}

    # --- 1. disk ------------------------------------------------------------
    steps.append(run("Release the disk", "sh", "-c", RELEASE, "sh", plan.disk, t))
    if m:
        steps += [
            run("Check that the partitions are still the same", "sh", "-c", SAME_TABLE, "sh", plan.disk, m.table),
            run("Erase old signatures", "wipefs", "--all", *m.formatted().values()),
            *([run("Let an old BIOS start the disk", "sh", "-c", ACTIVATE, "sh", plan.disk)]
              if plan.firmware == "bios" and m.label == "gpt" else ()),
        ]
    elif plan.free:
        steps += [
            run("Add partitions in the free space", "sh", "-c", ADD_PARTITIONS, "sh", plan.disk, plan.free.table,
                stdin=plan.free.sfdisk_script(plan.part_uuids, own_boot)),
            run("Wait for partitions", "sh", "-c", WAIT_PARTITIONS, "sh", esp, partition,
                *((boot,) if own_boot else ())),
        ]
    else:
        steps += [
            run("Erase old signatures", "wipefs", "--all", plan.disk),
            run("Partition the disk (GPT)", "sfdisk", "--wipe", "always",
                "--wipe-partitions", "always", plan.disk, stdin=disks.sfdisk_script(own_boot)),
            *([run("Let an old BIOS start the disk", "sh", "-c", ACTIVATE, "sh", plan.disk)]
              if plan.firmware == "bios" else ()),
            run("Wait for partitions", "udevadm", "settle"),
        ]
    if esp and "/boot/efi" not in kept:
        steps.append(run("Format EFI system partition", "mkfs.vfat", "-F", "32", "-n", "ESP", esp))
    if own_boot:
        steps.append(run("Format /boot (ext4)", "mkfs.ext4", "-F", "-L", "boot", boot))
    if "/home" in uses and "/home" not in kept:
        steps.append(run(f"Format /home ({plan.filesystem})", f"mkfs.{plan.filesystem}",
                         "-F" if plan.filesystem == "ext4" else "-f", "-L", "home", uses["/home"]))
    if "swap" in uses:
        steps.append(run("Format the swap partition", "mkswap", "--label", "swap", uses["swap"]))
    if encrypted:
        steps += [
            run("Encrypt the disk", "cryptsetup", "luksFormat", "--batch-mode", "--type", "luks2",
                "--uuid", plan.luks_uuid, "--key-file", "-", partition,
                stdin=plan.encryption_password, secret=True),
            run("Open the encrypted disk", "cryptsetup", "open", "--allow-discards", "--key-file", "-",
                partition, Path(CRYPT).name, stdin=plan.encryption_password, secret=True),
        ]
    if plan.filesystem == "ext4":
        steps.append(run("Format root (ext4)", "mkfs.ext4", "-F", "-L", "yoicore", root))
    else:
        steps += [
            run("Format root (btrfs)", "mkfs.btrfs", "-f", "-L", "yoicore", root),
            run("Make the btrfs subvolumes", "sh", "-c", MAKE_SUBVOLUMES, "sh", root, t,
                "@", "@snapshots", *subvolumes),
        ]

    # --- 2. mount and unpack ------------------------------------------------------
    btrfs = plan.filesystem == "btrfs"
    fs_opts = "noatime,compress=zstd" if btrfs else "noatime"
    steps += [
        run("Create mount point", "mkdir", "-p", t),
        run("Mount root", "mount", *(("-o", f"{fs_opts},subvol=@") if btrfs else ()), root, t),
        *(run(f"Mount {where}", "mount", "--mkdir", "-o", f"{fs_opts},subvol={name}", root, f"{t}{where}")
          for name, where in subvolumes.items() if btrfs),
        *([run("Mount /home", "mount", "--mkdir", "-o", "noatime", uses["/home"], t / "home")]
          if "/home" in uses else ()),
        *([run("Create /boot", "mkdir", "-p", t / "boot"),
           run("Mount /boot", "mount", boot, t / "boot")] if own_boot else ()),
        *([run("Create /boot/efi", "mkdir", "-p", t / "boot/efi"),
           run("Mount EFI system partition", "mount", esp, t / "boot/efi")] if esp else ()),
        # The medium's own squashfs (C54): the live system boots from it too.
        run("Unpack the system" + (" and start the download of the desktop" if plan.desktop != "none" else ""),
            "unsquashfs", "-force", "-no-progress", "-dest", t, rootfs,
            beside=("unshare", "--mount", "sh", "-c", DOWNLOAD, "sh", t / "var/cache/yoi/pkgs",
                    *_desktop_packages(plan)) if plan.desktop != "none" else ()),
    ]

    # --- 3. configuration files ---------------------------------------------------------
    home_fs = ()
    if "/home" in uses:
        home_type = m.part("/home").fstype if "/home" in kept else plan.filesystem
        home_fs = (home_type, "noatime", 0 if home_type == "btrfs" else 2)
    # No subvol= for /: the kernel's command line names it, also in an earlier version.
    steps.append(Step("Write /etc/fstab", "fstab", path=str(t / "etc/fstab"), fstab=(
        (root, "/", plan.filesystem, fs_opts, 0 if btrfs else 1),
        *((root, where, "btrfs", f"{fs_opts},subvol={name}", 0) for name, where in subvolumes.items() if btrfs),
        *(((boot, "/boot", "ext4", "noatime", 2),) if own_boot else ()),
        *(((esp, "/boot/efi", "vfat", "umask=0077", 2),) if esp else ()),
        *(((uses["/home"], "/home", *home_fs),) if home_fs else ()),
        *(((uses["swap"], "none", "swap", "sw", 0),) if "swap" in uses else ()),
    )))
    steps += [
        write("Set hostname", t / "etc/conf.d/hostname", f'hostname="{plan.hostname}"\n'),
        write("Set keymap", t / "etc/conf.d/keymaps",
              f'keymap="{plan.keymap}"\nwindowkeys="YES"\nfix_euro="NO"\n'),
        *xkb_steps(plan, t),
        write("Select locale", t / "etc/locale.gen", f"{plan.locale} {_charset(plan.locale)}\n"),
        write("Set default language", t / "etc/env.d/02locale",
              f'LANG="{plan.locale}"\nLC_COLLATE="C.UTF-8"\n'),
        run("Set timezone", "ln", "-sf", f"/usr/share/zoneinfo/{plan.timezone}",
            t / "etc/localtime"),
        write("Record timezone", t / "etc/timezone", f"{plan.timezone}\n"),
    ]

    # --- 4. chroot ------------------------------------------------------------------------------
    steps += [
        run("Mount /proc", "mount", "--types", "proc", "/proc", t / "proc"),
        # rslave: unmounting them at the end must not unmount those of the running system
        run("Mount /sys", "mount", "--rbind", "--make-rslave", "/sys", t / "sys"),
        run("Mount /dev", "mount", "--rbind", "--make-rslave", "/dev", t / "dev"),
        run("Mount /run", "mount", "--bind", "--make-rslave", "/run", t / "run"),
        chroot(plan, "Generate locales", "locale-gen"),
        chroot(plan, "Apply environment", "env", "PORTAGE_CONFIGROOT=/usr/share/yoicore/engine",
               "/usr/lib/yoi/env-update"),
    ]

    # --- 5. users and sudo ----------------------------------------------------------------------
    u = plan.user
    useradd = ("useradd", "--create-home", "--groups", ",".join(u.groups), "--shell", "/bin/bash", u.name)
    if "/home" in kept:
        useradd = ("sh", "-c", OWNER_OF_HOME, "sh", *useradd)
    steps.append(chroot(plan, f"Create user {u.name}", *useradd))
    if u.password_hash:
        steps.append(chroot(plan, f"Set password of {u.name}", "chpasswd", "--encrypted",
                            stdin=f"{u.name}:{u.password_hash}\n", secret=True))
    else:
        steps.append(chroot(plan, f"Set password of {u.name}", "chpasswd",
                            stdin=f"{u.name}:{u.password}\n", secret=True))
    if u.sudo:
        steps += [
            write("Allow the wheel group to use sudo", t / "etc/sudoers.d/10-wheel",
                  "# Written by yoi-installer: members of wheel may run any command.\n"
                  "%wheel ALL=(ALL:ALL) ALL\n", mode=0o440),
            chroot(plan, "Check sudoers syntax", "visudo", "--check", "--file",
                   "/etc/sudoers.d/10-wheel"),
        ]
    if plan.root_password_hash:
        steps.append(chroot(plan, "Set root password", "chpasswd", "--encrypted",
                            stdin=f"root:{plan.root_password_hash}\n", secret=True))
    elif plan.root_password:
        steps.append(chroot(plan, "Set root password", "chpasswd",
                            stdin=f"root:{plan.root_password}\n", secret=True))
    else:
        steps.append(chroot(plan, "Lock the root account", "passwd", "--lock", "root"))

    if plan.ssh_authorized_keys:
        home = Path("/home") / u.name
        steps += [
            write(f"Authorize SSH keys of {u.name}", t / home.relative_to("/") / ".ssh/authorized_keys",
                  "".join(k + "\n" for k in plan.ssh_authorized_keys), mode=0o600,
                  append="/home" in kept),
            chroot(plan, "Give the SSH keys to the user", "chown", "-R",
                   f"{u.name}:{u.name}", home / ".ssh"),
        ]

    # --- 6. services -------------------------------------------------------------------
    services = plan.services + (("sshd",) if plan.ssh_authorized_keys else ())
    if plan.desktop != "none":       # NetworkManager runs the network there (C69)
        services = tuple(s for s in services if s != "dhcpcd")
    for svc in services:
        steps.append(chroot(plan, f"Enable service {svc}", "rc-update", "add", svc, "default"))

    # --- 6b. desktop (architecture C51) ------------------------------------------------------------
    if plan.desktop != "none":
        steps += _desktop_steps(plan, t)
    else:   # it makes XDG_RUNTIME_DIR, without which each login says "user.NAME failed to start"
        steps += [chroot(plan, "Enable service dbus", "rc-update", "add", "dbus", "default"),
                  chroot(plan, "Enable service elogind", "rc-update", "add", "elogind", "boot")]

    if plan.wifi:
        steps += _wifi_steps(plan, t)

    # --- 7. bootloader -------------------------------------------------------------------------------------
    shared_esp = "/boot/efi" in kept
    if plan.firmware == "uefi":
        # --removable installs EFI/BOOT/BOOTX64.EFI: boots without NVRAM entries
        # (firmware that forgets them, VMs with volatile variables).
        # On an EFI partition that is kept, that file can start another system.
        steps.append(chroot(plan, "Install GRUB (UEFI)", "grub-install",
                            "--target=x86_64-efi", "--efi-directory=/boot/efi",
                            "--bootloader-id=yoiCore", *(("--no-nvram",) if shared_esp else ("--removable",))))
        if shared_esp:
            steps.append(chroot(plan, "Start yoiCore by default if nothing else does", "sh", "-c", FALLBACK))
    else:
        steps.append(chroot(plan, "Install GRUB (BIOS)", "grub-install",
                            "--target=i386-pc", plan.disk))
    cmdline = plan.kernel_cmdline
    if encrypted:
        steps += [
            # Also for the kernels to come.
            write("Let the start ask for the password", t / "etc/dracut.conf.d/50-yoicore-encryption.conf",
                  "# Written by yoi-installer: the root file system is encrypted.\n"
                  'add_dracutmodules+=" crypt i18n "\ni18n_install_all="yes"\n'),
            chroot(plan, "Make the start files again", "dracut", "--force", "--regenerate-all"),
        ]
        # The name too: grub-mkconfig writes root=/dev/mapper/yoicore-root.
        cmdline = (f"rd.luks.uuid={plan.luks_uuid} rd.luks.name={plan.luks_uuid}={Path(CRYPT).name} "
                   "rd.luks.allow-discards "
                   f"rd.vconsole.keymap={plan.keymap} {cmdline}").rstrip()
    if cmdline:
        steps.append(write("Add kernel parameters", t / "etc/default/grub",
                           "\n# Added by yoi-installer\n"
                           f'GRUB_CMDLINE_LINUX="{cmdline}"\n', append=True))
        if "console=ttyS0" in plan.kernel_cmdline:
            steps.append(write("Login prompt on the serial console", t / "etc/inittab",
                               "\n# Added by yoi-installer (serial console)\n"
                               "s0:12345:respawn:/sbin/agetty -L 115200 ttyS0 vt100\n",
                               append=True))
    if own_boot:    # GRUB cannot read /usr on an encrypted disk, nor in an earlier version
        steps.append(chroot(plan, "Copy the GRUB theme to /boot", "cp", "--recursive",
                            "/usr/share/grub/themes", "/boot/grub/"))
    # The theme comes with app-misc/yoicore-branding (part of the root file system).
    steps.append(write("Use the yoiCore GRUB theme", t / "etc/default/grub",
                       "\n# Added by yoi-installer (app-misc/yoicore-branding)\n"
                       f'GRUB_THEME="{"/boot/grub" if own_boot else "/usr/share/grub"}/themes/yoicore/theme.txt"\n'
                       'GRUB_GFXMODE="1280x800,auto"\n'
                       # Else a line for each entry of the firmware: network cards, shell...
                       'GRUB_DISABLE_BOOTNEXT="true"\n', append=True))
    if plan.firmware == "uefi":
        steps.append(run("Look for other systems, for the boot menu", "sh", "-c", OTHER_SYSTEMS, "sh",
                         t / "etc/grub.d/35_other-systems", plan.disk, *(plan.free.esps if plan.free else ()),
                         *(p.node for p in (m.parts if m else ())
                           if p.is_esp and p.node not in m.formatted().values())))
    steps.append(chroot(plan, "Write GRUB configuration", "grub-mkconfig",
                        "--output=/boot/grub/grub.cfg"))

    if plan.firmware == "uefi":
        steps.append(run("Start yoiCore before the other boot entries", "sh", "-c", BOOT_ENTRY,
                         "sh", plan.disk, m.part("/boot/efi").uuid if m else plan.part_uuids[0] if plan.free else "2",
                         r"\EFI\yoiCore\grubx64.efi" if shared_esp else r"\EFI\BOOT\BOOTX64.EFI"))

    # --- 8. finish -----------------------------------------------------------------------------------------------
    steps += [
        run("Keep the log of the installation", "sh", "-c",
            'install -m 600 /var/log/yoi-installer.log "$1/var/log/" || :', "sh", t),
        run("Flush writes", "sync"),
        run("Unmount everything", "sh", "-c", UNMOUNT, "sh", t),
        *([run("Close the encrypted disk", "cryptsetup", "close", CRYPT)] if encrypted else ()),
    ]
    return steps


CRYPT = "/dev/mapper/yoicore-root"

# Some old BIOSes skip a disk without an active entry; a Mac may refuse one that has it.
ACTIVATE = """grep -qs Apple /sys/class/dmi/id/sys_vendor || exec sfdisk --activate "$1" 1"""

# Besides @ (the system) and @snapshots: what stays when the system goes back to an
# earlier version (yoi rollback, architecture C99; yoi2/src/snapshot.rs).
SUBVOLUMES = {"@home": "/home", "@log": "/var/log", "@flatpak": "/var/lib/flatpak"}
MAKE_SUBVOLUMES = """root=$1 t=$2; shift 2
mkdir -p "$t" && mount "$root" "$t" || exit
for name; do btrfs subvolume create "$t/$name" || exit; done
umount "$t\""""

# The live system has the packages of the image, so its yoi finds what the new one will need.
# The files go to the new disk, not into memory; the mount ends with this process. It is stopped
# with the unpacking: the installation goes on with the download, and unpacks packages meanwhile.
DOWNLOAD = """mkdir -p "$1" /var/cache/yoi/pkgs && mount --bind "$1" /var/cache/yoi/pkgs && shift &&
exec yoi --yes --no-scripts --download-only install "$@\""""

# An earlier attempt, or a system found on the disk (LVM, swap), may hold it.
RELEASE = """if mountpoint -q "$2"; then
	umount --recursive "$2" || { fuser --ismountpoint --kill --mount "$2"; sleep 1; umount --recursive "$2"; }
fi
for dev in $(lsblk --noheadings --raw --paths --output NAME "$1" | tac); do
	swapoff "$dev"
	umount "$dev"
	case $dev in /dev/mapper/*) dmsetup remove --retry "$dev" ;; esac
done 2>/dev/null
true"""

SAME_TABLE = """[ "$(sfdisk --json "$1" | sha256sum)" = "$2  -" ] || {
	echo 'The partitions changed since you chose the disk. Nothing was written: choose it again.'
	exit 1
}
"""

# The last look before the table is written; sfdisk itself refuses a region that is not free.
ADD_PARTITIONS = SAME_TABLE + """exec sfdisk --append --wipe never --wipe-partitions always "$1\""""

WAIT_PARTITIONS = """for i in 1 2 3 4 5 6 7 8 9 10; do
	udevadm settle
	ready=1
	for dev; do [ -b "$dev" ] || ready=; done
	[ -z "$ready" ] || exit 0
	sleep 1
done
echo 'the new partitions do not appear'
exit 1"""

# number DISK UUID: the number of a partition in the table.
PARTITION_NUMBER = r"""number() {
	sfdisk --dump "$1" | sed -nE "s/^[^ ]*[^0-9]([0-9]+) : .*uuid=$2(,.*)?\$/\1/Ip"
}
"""

# Without a number, sfdisk --delete would delete every partition.
REMOVE_ADDED = PARTITION_NUMBER + """disk=$1; shift
for uuid; do
	n=$(number "$disk" "$uuid")
	[ -z "$n" ] || sfdisk --delete --wipe never "$disk" "$n"
done"""

# FILE DISK ESP...: the EFI partitions to look into before those of the other disks.  They are
# only read.  No os-prober: it would look into every partition at each new kernel, for the same
# entry.  GRUB starts their own loader: each system keeps its kernels and options.  Never a failure: the disk is changed already, and it is only a menu entry.
OTHER_SYSTEMS = rf"""file=$1 target=$2; shift 2
medium=$(findmnt --noheadings --output SOURCE /run/initramfs/live)
[ -z "$medium" ] || medium=$(lsblk --inverse --noheadings --raw --paths --output NAME "$medium" | tr '\n' ' ')
for disk in $(lsblk --nodeps --noheadings --raw --paths --output NAME); do
	case " $target $medium " in *" $disk "*) continue ;; esac
	case $(lsblk --nodeps --noheadings --raw --output RM,TRAN "$disk") in 1*|*usb) continue ;; esac
	set -- "$@" $(sfdisk --dump "$disk" | sed -nE 's/^([^ ]+) : .*type={disks.GUID_ESP}.*/\1/Ip')
done
""" + r"""dir=$(mktemp -d) || exit 0
names=,
entry() { # NAME LOADER ESP
	uuid=$(blkid --match-tag UUID --output value "$3") && [ "$uuid" ] || return 0
	name=$1
	case $names in *",$name,"*) name="$1 (${3#/dev/})" ;; esac
	names=$names$name,
	[ -e "$file" ] || printf '%s\n' '#!/bin/sh' '# Written by yoi-installer.' 'exec tail -n +4 "$0"' > "$file"
	cat >> "$file" <<-EOF
		menuentry '$name' --class $(echo "$1" | tr 'A-Z ' 'a-z-') {
			insmod part_gpt
			insmod part_msdos
			insmod fat
			insmod chain
			search --no-floppy --fs-uuid --set=root $uuid
			chainloader $2
		}
	EOF
	chmod 755 "$file"
}
for esp; do
	# The EFI partition that yoiCore shares is mounted to write: then "ro" is refused.
	mount -t vfat -o ro "$esp" "$dir" 2>/dev/null || mount -t vfat "$esp" "$dir" || continue
	# The names come from a disk: nothing that GRUB or the shell would read as a command.
	found=$(cd "$dir/EFI" 2>/dev/null && for loader in Microsoft/Boot/bootmgfw.efi */grubx64.efi */shimx64.efi */systemd-bootx64.efi; do
		[ -f "$loader" ] && printf '%s\n' "$loader"
	done | grep -xE '[A-Za-z0-9._/-]+' | sort -t / -k 1,1 -u)
	umount "$dir"
	for loader in $found; do
		case $(echo "${loader%%/*}" | tr A-Z a-z) in
			boot|yoicore) ;;
			microsoft) entry Windows "/EFI/$loader" "$esp" ;;
			systemd) entry 'Other Linux' "/EFI/$loader" "$esp" ;;
			*) entry "$(echo "${loader%%/*}" | sed 's/^./\U&/')" "/EFI/$loader" "$esp" ;;
		esac
	done
done
rmdir "$dir"
[ -e "$file" ] || echo 'no other system found: if there is one, it starts from the boot menu of the computer'"""

# Without an entry of its own, the firmware can start the installation medium again when it is
# still plugged in.  A firmware that refuses still finds BOOTX64.EFI: no failure.
BOOT_ENTRY = PARTITION_NUMBER + r"""part=$2
case $part in *-*) part=$(number "$1" "$part") ;; esac
mountpoint -q /sys/firmware/efi/efivars ||
	mount -t efivarfs efivarfs /sys/firmware/efi/efivars
for n in $(efibootmgr | sed -nE 's/^Boot([0-9A-F]{4})[* ] yoiCore([[:space:]].*)?$/\1/p'); do
	efibootmgr --quiet --bootnum "$n" --delete-bootnum
done
efibootmgr --quiet --create --disk "$1" --part "$part" --label yoiCore \
	--loader "$3" || echo 'no boot entry: the firmware refused it'
"""

# A user of the same name as in the system before must own the files that were kept.
OWNER_OF_HOME = """for name; do :; done
command=$1; shift
uid=$(stat -c %u "/home/$name" 2>/dev/null) && [ "$uid" -ge 1000 ] && set -- --uid "$uid" "$@"
exec "$command" "$@\""""

FALLBACK = """cd /boot/efi/EFI || exit
[ -e BOOT/BOOTX64.EFI ] || { mkdir -p BOOT && cp yoiCore/grubx64.efi BOOT/BOOTX64.EFI; }"""

# A program that a package's script left running (a dbus or gpg agent) keeps the
# target busy.  --ismountpoint: never the live system's own programs.
UNMOUNT = """for i in 1 2 3 4 5; do
	umount --recursive "$1" && exit
	fuser --ismountpoint --kill --mount "$1"
	sleep 1
done
sync
umount --recursive --lazy "$1\""""

GREETD_CONFIG = """# Written by yoi-installer: advina's login screen (gui-wm/advina).
# If it cannot start, greetd's text login (agreety) comes instead.
[terminal]
vt = 7

[default_session]
command = "sh -c '/usr/bin/advina-compositor --greeter || exec agreety --cmd /bin/sh'"
user = "greetd"
"""


# The text login screen of the other Wayland desktops; F3 lists the sessions.
TUIGREET_CONFIG = """# Written by yoi-installer.
[terminal]
vt = 7

[default_session]
command = "tuigreet --time --remember --remember-session"
user = "greetd"
"""

# COSMIC's own login screen (cosmic-greeter-start of cosmic-base/cosmic-greeter).
COSMIC_CONFIG = """# Written by yoi-installer.
# If it cannot start, greetd's text login (agreety) comes instead.
[terminal]
vt = 7

[general]
service = "cosmic-greeter"

[default_session]
command = "sh -c 'cosmic-greeter-start || exec agreety --cmd /bin/sh'"
user = "cosmic-greeter"
"""

# SDDM offers the session used last, else the first of the Wayland ones: for LXQt, labwc.
CHROOT_CHECK = "etc/kernel/preinst.d/05-check-chroot.install"
# Of @yoicore-hardware; the window "yoi" enables them too (yoi-welcome-helper).
HARDWARE_SERVICES = ("switcheroo-control", "iio-sensor-proxy")
# rc-update fails for a service that is not there.
ENABLE_IF_INSTALLED = '[ ! -e "/etc/init.d/$1" ] || rc-update add "$1" default'
# Session files that do not have the name of the desktop.
SESSIONS = {"budgie": "budgie-desktop", "dms": "niri-dms", "e16": "e16-session",
            "gnome-flashback": "gnome-flashback-metacity", "icewm": "icewm-session",
            "lxde": "LXDE", "pantheon": "pantheon-wayland", "windowmaker": "wmaker"}
SDDM_SESSIONS = {"kde": "wayland-sessions/plasma", "lxqt": "xsessions/lxqt"}


def _login_steps(plan: InstallPlan, t: Path, login: str) -> list[Step]:
    if login == "cosmic-greeter":
        return [
            write("Set the login screen (cosmic-greeter)", t / "etc/greetd/config.toml", COSMIC_CONFIG),
            chroot(plan, "Let the login screen use the display", "usermod", "--append",
                   "--groups", "seat,video,input", "cosmic-greeter"),
        ]
    if login == "greetd":
        advina = plan.desktop == "advina"
        last = "var/cache/tuigreet/lastsession-path"
        # The set of dms has niri's own session too.
        remember = [] if plan.desktop not in SESSIONS else [
            write("Set the default session", t / last,
                  f"/usr/share/wayland-sessions/{SESSIONS[plan.desktop]}.desktop"),
            chroot(plan, "Let tuigreet remember the session", "chown", "greetd:greetd", f"/{last}"),
        ]
        return remember + [
            write("Set the login screen (greetd)", t / "etc/greetd/config.toml",
                  GREETD_CONFIG if advina else TUIGREET_CONFIG),
            chroot(plan, "Let the login screen use the display", "usermod", "--append",
                   "--groups", "seat,video,input", "greetd"),
        ]
    steps = [write(f"Set the login screen ({login})", t / "etc/conf.d/display-manager",
                   f'# Written by yoi-installer.\nCHECKVT=7\nDISPLAYMANAGER="{login}"\n')]
    if login == "lightdm":
        steps.append(write("Set the default session", t / "etc/lightdm/lightdm.conf.d/50-yoicore.conf",
                           f"[Seat:*]\nuser-session={SESSIONS.get(plan.desktop, plan.desktop)}\n"))
    elif login == "sddm":
        steps += [
            write("Set the default session", t / "var/lib/sddm/state.conf",
                  f"[Last]\nSession=/usr/share/{SDDM_SESSIONS[plan.desktop]}.desktop\n"),
            chroot(plan, "Let SDDM remember the session", "chown", "sddm:sddm",
                   "/var/lib/sddm/state.conf"),
        ]
        if plan.desktop == "kde":
            steps.append(write("Give SDDM the look of Plasma", t / "etc/sddm.conf.d/50-yoicore.conf",
                               "[Theme]\nCurrent=breeze\n"))
            steps.append(write("Set the picture of the login screen",
                               t / "usr/share/sddm/themes/breeze/theme.conf.user",
                               "[General]\ntype=image\nbackground=/usr/share/backgrounds/yoicore.png\n"))
    return steps


# Typing Japanese, Chinese or Korean: the engine of each language (C119). GNOME and
# Cinnamon know IBus themselves; elsewhere Fcitx picks the engine of the locale.
INPUT_ENGINES = {"ja": ("anthy", "anthy"), "ko": ("hangul", "hangul"),
                 "zh_CN": ("chinese-addons", "libpinyin"), "zh_SG": ("chinese-addons", "libpinyin")}


def _input_method(plan: InstallPlan, t: Path) -> tuple[tuple[str, ...], list[Step]]:
    """The packages and the settings of the input method of the language, if it needs one."""
    engine = INPUT_ENGINES.get(plan.locale[:2]) or INPUT_ENGINES.get(plan.locale[:5])
    if not engine:
        return (), []
    if plan.desktop in ("gnome", "gnome-flashback", "cinnamon", "budgie", "pantheon"):
        return ("app-i18n/ibus", f"app-i18n/ibus-{engine[1]}"), []
    packages = tuple(f"app-i18n/fcitx{part}" for part in ("", "-qt", "-gtk", "-configtool", f"-{engine[0]}"))
    if plan.desktop == "kde":
        # KWin starts Fcitx itself; the variable is for X11 programs.
        return packages, [
            write("Let KWin start the input method", t / "etc/xdg/kwinrc",
                  "[Wayland]\nInputMethod=/usr/share/applications/fcitx5-wayland-launcher.desktop\n"),
            write("Set the input method", t / "etc/profile.d/input-method.sh", "export XMODIFIERS=@im=fcitx\n")]
    return packages, [write("Set the input method", t / "etc/profile.d/input-method.sh",
                            "export XMODIFIERS=@im=fcitx GTK_IM_MODULE=fcitx QT_IM_MODULE=fcitx\n")]


def _desktop_packages(plan: InstallPlan) -> tuple[str, ...]:
    # 362 MiB of driver only for its card; @yoicore-hardware adds it later.
    hardware = "@yoicore-hardware" if plan.nvidia else "@yoicore-hardware-common"
    # @yoicore-desktop is advina with @yoicore-hardware (drivers) and flatpak.
    if plan.desktop != "advina":
        sets = (f"@yoicore-desktop-{plan.desktop}", hardware, "sys-apps/flatpak")
    else:
        sets = ("@yoicore-desktop",) if plan.nvidia else ("@yoicore-advina", hardware, "www-client/firefox-bin")
    return sets + _input_method(plan, plan.target)[0]


def _desktop_steps(plan: InstallPlan, t: Path) -> list[Step]:
    """The desktop's set from the yoiCore binhost (C54), its login screen and services."""
    login = DESKTOPS[plan.desktop][1]
    sets = _desktop_packages(plan)
    # greetd's compositors reach the display and the keyboard through seatd, the others
    # through elogind. Not the group "input": every program could read what is typed.
    # plugdev: NetworkManager lets its members add networks without a password.
    greetd = {"greetd": ("seatd", "greetd"),
              "cosmic-greeter": ("seatd", "cosmic-greeter-daemon", "greetd")}.get(login)
    # lpadmin, scanner: add printers, use a scanner.
    groups = ("seat,video," if greetd else "") + "plugdev,lpadmin,scanner"
    services = ["dbus", *(greetd or ("display-manager",)),
                "NetworkManager", "bluetooth", "power-profiles-daemon",
                # @yoicore-daily (C95): firewall, printers, swap in memory, weekly jobs
                "ufw", "avahi-daemon", "cupsd", "ipp-usb", "zram-init", "cronie"]
    steps = [
        # Mounted over its copy: after a cut of the network, the live one is written anew.
        run("Copy the network's DNS settings", "sh", "-c",
            'cp --dereference /etc/resolv.conf "$1" && mount --bind /etc/resolv.conf "$1"', "sh",
            t / "etc/resolv.conf"),
        # The list first: one on the target would be from an earlier attempt.
        chroot(plan, "Download the package list", "yoi", "refresh", tries=3),
        # The drivers can bring a newer kernel than the ISO's: without this file,
        # installkernel makes no initramfs in a chroot (as in pipeline/make-iso.sh).
        write("Allow a new kernel to be installed", t / CHROOT_CHECK, ""),
        chroot(plan, f"Install the desktop {plan.desktop} ({' '.join(sets)})", "yoi", "--yes",
               "install", *sets, tries=3),
        run("Restore the check of new kernels", "rm", "-f", t / CHROOT_CHECK),
        *_login_steps(plan, t, login),
        *_input_method(plan, t)[1],
        chroot(plan, f"Let {plan.user.name} use the display, Wi-Fi and printers", "usermod", "--append",
               "--groups", groups, plan.user.name),
    ]
    if plan.desktop != "advina":     # advina: D-Bus starts it at the first login
        steps.append(chroot(plan, "Enable service elogind", "rc-update", "add", "elogind", "boot"))
    return steps + [chroot(plan, f"Enable service {svc}", "rc-update", "add", svc, "default")
                    for svc in services] + [
        chroot(plan, f"Enable service {svc}", "sh", "-c", ENABLE_IF_INSTALLED, "sh", svc)
        for svc in HARDWARE_SERVICES]


def _wifi_steps(plan: InstallPlan, t: Path) -> list[Step]:
    """The installed system knows the network of the installation."""
    if plan.desktop == "none":           # iwd, as on the live medium
        return [run("Keep the Wi-Fi network", "cp", "--archive", "/var/lib/iwd", t / "var/lib/"),
                chroot(plan, "Enable service iwd", "rc-update", "add", "iwd", "default")]
    ssid, password = plan.wifi
    text = ("[connection]\nid=yoicore-wifi\ntype=wifi\n\n"
            # as bytes: a name may hold any character
            f"[wifi]\nssid={''.join(f'{b};' for b in ssid.encode())}\n"
            + ("hidden=true\n" if plan.wifi_hidden else ""))
    if password:
        psk = password.replace("\\", "\\\\")
        psk = re.sub("^ +", lambda m: "\\s" * len(m[0]), psk)
        text += f"\n[wifi-security]\nkey-mgmt=wpa-psk\npsk={psk}\n"
    return [write("Keep the Wi-Fi network",
                  t / "etc/NetworkManager/system-connections/yoicore-wifi.nmconnection",
                  text, mode=0o600)]


def _charset(locale: str) -> str:
    return locale.split(".", 1)[1].split("@")[0] if "." in locale else "UTF-8"   # vi_VN


def render_fstab(entries, uuid_of) -> str:
    lines = ["# /etc/fstab — written by yoi-installer",
             "# <fs>\t<mountpoint>\t<type>\t<opts>\t<dump>\t<pass>"]
    for dev, mnt, fstype, opts, passno in entries:
        lines.append(f"UUID={uuid_of(dev)}\t{mnt}\t{fstype}\t{opts}\t0\t{passno}")
    return "\n".join(lines) + "\n"
