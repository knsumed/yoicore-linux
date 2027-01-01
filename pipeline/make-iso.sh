#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Build the hybrid live ISO (architecture §11, C54, roadmap J4).
#
#   1. system  stage3 + kernel + firmware + yoi-installer, from binpkgs only:
#              the one system image, booted live and unpacked by the installer
#   2. overlay live-only settings (autologin into the installer, no root
#              password, hostname, /run/yoicore link to the payload)
#   3. initrd  dracut --no-hostonly with dmsquash-live and yoicore-live
#              (pipeline/dracut: copies the overlay over the booted root)
#   4. squash  system tree -> yoicore/yoicore-rootfs.squashfs (zstd)
#   5. iso     payload checksums signed first, then grub-mkrescue (BIOS + UEFI,
#              hybrid MBR/GPT), volume YOICORE
#   6. sign    SHA256SUMS (+ .asc with the S-iso subkey): one inside the ISO
#              for the installer, one next to the ISO for downloads
# The desktop is not on the medium: the installer downloads it from the
# binhost (C54).
#
# Requirements on the build machine: squashfs-tools, libisoburn (xorriso),
# mtools, grub (efi-64 + pc platforms), dracut, gnupg, git; binpkgs of
# sys-kernel/vanilla-kernel, sys-kernel/dracut, sys-kernel/installkernel,
# app-misc/yoicore-branding, app-admin/yoi-installer, sys-fs/squashfs-tools,
# sys-fs/lvm2, sys-fs/btrfs-progs and net-wireless/iwd in PKGDIR (built by pipeline/build.sh).
#
# Environment:
#   STAGE3        stage3 tarball (required)
#   PKGDIR        binpkgs to install from (default /var/cache/binpkgs)
#   YOI_ISO_KEY   S-iso subkey fingerprint; unset = unsigned build
#   OUT           output directory (default work/iso-out)
#   WORK          scratch directory (default work/iso)
#
# Usage: STAGE3=... pipeline/make-iso.sh          (root)
# Check: tests/vm/boot-iso.sh OUT/yoicore-<date>-x86_64.iso (test plan I-3)
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
top=$(cd "${here}/.." && pwd)
# shellcheck source=../bootstrap/lib.sh
source "${top}/bootstrap/lib.sh"

: "${STAGE3:?set STAGE3 to a stage3-yoicore-*.tar.zst}"
PKGDIR=${PKGDIR:-/var/cache/binpkgs}
OUT=${OUT:-${top}/work/iso-out}
WORK=${WORK:-${top}/work/iso}
date=$(date -u +%Y%m%d)
iso_name="yoicore-${date}-x86_64.iso"
label=YOICORE
target=${WORK}/target overlay=${WORK}/live-overlay iso=${WORK}/iso

require_root
for t in mksquashfs grub-mkrescue xorriso mformat zstd git; do
	command -v "${t}" >/dev/null || die "missing ${t} on the build machine"
done

cleanup() {
	[[ -d ${target} ]] || return 0
	if mountpoint -q "${target}/var/cache/binpkgs"; then umount "${target}/var/cache/binpkgs"; fi
	umount_kernfs "${target}" || true
}
trap cleanup EXIT
# A previous, interrupted run may have left a half-built medium tree.
rm -rf "${iso:?}"

unpack_stage3() { # dir
	rm -rf "$1"
	mkdir -p "$1"
	tar --extract --numeric-owner --xattrs-include='*.*' --acls \
		--file "${STAGE3}" --directory "$1"
	# Ebuild repository snapshot (profile, sets): this checkout's, so the
	# installed system has a valid make.profile before its first sync.
	rm -rf "$1/var/db/repos/yoicore"
	mkdir -p "$1/var/db/repos"
	cp -a "${top}/repo/yoicore" "$1/var/db/repos/yoicore"
	# Both keep the number of the checkout's user (the stage3's /etc/portage
	# too): on the installed system that could be a person's account.
	chown -R 0:0 "$1/etc/portage" "$1/var/db/repos/yoicore"
}

emerge_binary() { # root atom...
	local r=$1
	shift
	mkdir -p "${r}/var/cache/binpkgs"
	mountpoint -q "${r}/var/cache/binpkgs" || mount --bind "${PKGDIR}" "${r}/var/cache/binpkgs"
	mount_kernfs "${r}"
	cp -L /etc/resolv.conf "${r}/etc/resolv.conf" 2>/dev/null || true
	# --usepkgonly: the ISO never compiles; a missing binpkg is an error.
	# Unsigned test builds (no YOI_ISO_KEY) also have unsigned binpkgs: the
	# stage3 requires signatures, so lift that for this emerge only.
	local unsigned=""
	[[ -n ${YOI_ISO_KEY:-} ]] || unsigned='FEATURES="-binpkg-request-signature"'
	CHROOT_DIR=${r} in_chroot -c "${unsigned} emerge --usepkgonly --getbinpkg=n --verbose --noreplace $*"
	umount "${r}/var/cache/binpkgs"
	umount_kernfs "${r}"
}

# --- 1. system tree ------------------------------------------------------------
msg "system tree"
unpack_stage3 "${target}"
mkdir -p "${target}/etc/portage/package.use"
echo "sys-kernel/installkernel dracut grub" > "${target}/etc/portage/package.use/iso-kernel"
# The settings of this checkout: the stage3 may carry older ones.
for f in make.conf/00-yoicore.conf binrepos.conf/yoicore.conf repos.conf/yoicore.conf; do
	install -D -m 0644 "${top}/config/client/etc/portage/${f}" "${target}/etc/portage/${f}"
done
# Unsigned build (no maintainer keys): its binhost and recipes are unsigned too, so
# the installed system trusts HTTPS (and the index checksums of the binpkgs).
if [[ -z ${YOI_ISO_KEY:-} ]]; then
	sed -i 's/^\(verify-signature\|sync-git-verify-commit-signature\) = true/\1 = false/' \
		"${target}"/etc/portage/{binrepos,repos}.conf/yoicore.conf
	# shellcheck disable=SC2016 # ${FEATURES} is for Portage, not this shell
	echo 'FEATURES="${FEATURES} -binpkg-request-signature"' > "${target}/etc/portage/make.conf/50-unsigned.conf"
fi
# installkernel refuses to run dracut in a chroot without a kernel command
# line; GRUB passes the real one at boot.  Override its check while building
# (the documented way), and drop the override before packing the tree.
chroot_ok=etc/kernel/preinst.d/05-check-chroot.install
mkdir -p "${target}/${chroot_ok%/*}"
touch "${target}/${chroot_ok}"
# openssh: the installer enables sshd when the answers carry SSH keys
# (used by the E2E tests to log into the installed system).
# yoicore-branding: the installer points GRUB_THEME at its GRUB theme.
# yoi-installer: runs on the live medium (one image: installed systems keep it).
# squashfs-tools: the installer unpacks this image with unsquashfs.
# lvm2: dmsetup, for the dm module that dracut's dmsquash-live uses.
# btrfs-progs: the installer offers btrfs (mkfs.btrfs).
# cryptsetup: it offers encryption, and the installed system opens its disk with it (C96).
# iwd: Wi-Fi without a cable (iwctl; dhcpcd gets the address), C69.  Enabled on
# the live medium only: with advina, NetworkManager uses wpa_supplicant.
# chrony: sets the clock; with a wrong one HTTPS fails, during the installation too (C93).
# openpgp-keys-yoicore: the public key and the installer's keyring
# (/etc/yoi/gnupg), once the maintainer has exported the key.
keys=()
if compgen -G "${top}/repo/yoicore/sec-keys/openpgp-keys-yoicore/files/*.asc" >/dev/null; then
	keys=(sec-keys/openpgp-keys-yoicore)
	# Portage needs its own keyring to install the first signed binpkg.
	"${top}/pipeline/keys/init-verify-keyring.sh" \
		"$(find "${top}/repo/yoicore/sec-keys/openpgp-keys-yoicore/files" -name '*.asc' | sort | tail -1)" \
		"${target}/etc/portage/gnupg"
else
	# No key yet: take it out of @system (as the builder does), or the
	# @system update below and later ones on installed systems fail.
	mkdir -p "${target}/etc/portage/profile"
	echo '-*sec-keys/openpgp-keys-yoicore' >> "${target}/etc/portage/profile/packages"
fi
# Package renames (profiles/updates) happen at the first emerge, which also deletes
# the signed binpkgs that name the old package: without the binpkgs, here.
mount_kernfs "${target}"
CHROOT_DIR=${target} in_chroot -c "emerge --usepkgonly --getbinpkg=n --noreplace sys-apps/baselayout"
umount_kernfs "${target}"
emerge_binary "${target}" sys-kernel/installkernel sys-kernel/dracut sys-kernel/vanilla-kernel \
	net-misc/openssh app-misc/yoicore-branding sys-kernel/linux-firmware sys-firmware/intel-microcode \
	app-admin/yoi-installer sys-fs/squashfs-tools sys-fs/lvm2 net-wireless/iwd \
	sys-fs/btrfs-progs sys-fs/cryptsetup net-misc/chrony "${keys[@]}"
# @system as the builder has it: the stage3 may predate a profile change
# (USE) or an update, and the binhost's packages were built against these.
emerge_binary "${target}" --update --deep --changed-use @system
# The installer's frames and arrows need a UTF-8 locale; the stage3 has none.
# (An empty locale.gen makes all 500 of them, 7 minutes and 230 MB, whenever
# glibc is updated; the installer writes the chosen one.)
echo 'C.UTF-8 UTF-8' > "${target}/etc/locale.gen"
# Portage was needed until here.  The installed system has yoi only: none of
# its settings, state and account (C101, C140).
install -D -o 0 -g 0 -m 0644 "${target}/etc/portage/binrepos.conf/yoicore.conf" "${target}/etc/yoi/binrepos.conf/yoicore.conf"
sed -i '/^# Moved to /d' "${target}/etc/yoi/binrepos.conf/yoicore.conf"
rm -f "${target}"/etc/yoi/binrepos.conf/._cfg*
mkdir -p "${target}/etc/yoi/sets" "${target}/var/lib/yoi"
# Without the maintainer's key: the change of @system above.
[[ ! -d ${target}/etc/portage/profile ]] || cp -r "${target}/etc/portage/profile" "${target}/etc/yoi/"
for f in world world_sets; do
	[[ ! -e ${target}/var/lib/portage/${f} ]] || install -o 0 -g 0 -m 0644 "${target}/var/lib/portage/${f}" "${target}/var/lib/yoi/${f}"
done
rm -rf "${target:?}/etc/portage" "${target}"/var/{lib,log,tmp}/portage
sed -i '/^portage:/d' "${target}"/etc/{passwd,group,shadow,gshadow}
sed -i -E 's/([:,])portage(,|$)/\1/; s/,$//' "${target}"/etc/{group,gshadow}
find "${target}/var" -xdev -group 250 -exec chgrp -h 0 {} +
# The stage3 has its own builds of its packages, and the tools they were made
# with: leave the latter out and take the published builds, or the first `yoi update` of a new system
# replaces 300 packages that have not changed.  An unsigned test build does not
# match the signed binhost: as it is.
if [[ -n ${YOI_ISO_KEY:-} ]]; then
	mount_kernfs "${target}"
	cp -L /etc/resolv.conf "${target}/etc/resolv.conf"
	CHROOT_DIR=${target} in_chroot -c "yoi --yes remove --unneeded && yoi --yes --reinstall update && yoi check"
	umount_kernfs "${target}"
fi
# A stage3 bootstrapped before 2026-12-24 gave this helper LFS's group id (18):
# D-Bus could start no service, elogind first, so no desktop session.
# shellcheck disable=SC2016 # expanded in the chroot
chroot "${target}" sh -c 'f=/usr/libexec/dbus-daemon-launch-helper; [ ! -e "$f" ] ||
	{ chown root:messagebus "$f" && chmod 4110 "$f"; }'
chroot "${target}" localedef --inputfile=C --charmap=UTF-8 C.UTF-8
kver=$(find "${target}/lib/modules" -mindepth 1 -maxdepth 1 -printf '%f\n' | sort -V | tail -1)
[[ -n ${kver} ]] || die "no kernel modules in the target tree"
rm -f "${target:?}/${chroot_ok}"
rm -rf "${target:?}/var/db/repos" "${target}/usr/bin/ebuild" "${target}/usr/sbin/env-update"
left=$(cd "${target}" && find usr/bin usr/sbin -name emerge -o -name ebuild -o -name portageq -o -name emaint)
[[ -z ${left} ]] || die "commands of Portage in the system: ${left}"

# --- 2. live overlay ------------------------------------------------------------------
# Copied over the booted root by the initramfs (pipeline/dracut/90yoicore-live):
# never part of the image the installer unpacks.
msg "live overlay"
[[ -n ${overlay} && ${overlay} != / ]] || die "bad overlay directory"
rm -rf "${overlay}"
mkdir -p "${overlay}"/{etc/conf.d,etc/local.d,etc/runlevels/default,root,usr/share/yoicore}
echo "yoicore-live" > "${overlay}/etc/hostname"
printf 'hostname="yoicore-live"\n' > "${overlay}/etc/conf.d/hostname"
# root without password on the live medium only (never on installed systems:
# the installer locks root, architecture §12).
cp -p "${target}/etc/shadow" "${overlay}/etc/shadow"
sed -i 's|^root:[^:]*:|root::|' "${overlay}/etc/shadow"
# OpenRC reports an error at boot when fstab has no line at all.
echo 'proc /proc proc noauto 0 0' > "${overlay}/etc/fstab"
# Autologin on tty1, then start the installer; serial login prompt (tests).
cp -p "${target}/etc/inittab" "${overlay}/etc/inittab"
sed -i 's|^c1:.*|c1:12345:respawn:/sbin/agetty --autologin root --noclear 38400 tty1 linux|' \
	"${overlay}/etc/inittab"
echo 's0:12345:respawn:/usr/share/yoicore/serial-getty' >> "${overlay}/etc/inittab"
install -m 0755 "${top}/pipeline/live/serial-getty" "${overlay}/usr/share/yoicore/"
# Terminal logo, shown before the installer starts.
install -m 0644 "${top}/branding/yoicore.ans" "${overlay}/usr/share/yoicore/logo.ans"
install -m 0644 "${top}/pipeline/live/bash_profile" "${overlay}/root/.bash_profile"
# dmsquash-live mounts the ISO at /run/initramfs/live; the installer reads
# /run/yoicore (installer/yoi_installer/plan.py).
install -m 0755 "${top}/pipeline/live/10-yoicore-payload.start" "${overlay}/etc/local.d/"
# Wi-Fi: no power saving, which slows the downloads, and an address without the seconds
# dhcpcd takes to see that nobody else has it.
mkdir -p "${overlay}/etc/iwd"
printf '[DriverQuirks]\nPowerSaveDisable=*\n' > "${overlay}/etc/iwd/main.conf"
{ cat "${target}/etc/dhcpcd.conf"; echo noarp; } > "${overlay}/etc/dhcpcd.conf"
# Services of the live system (rc-update add ... default).
for svc in local dhcpcd dbus iwd chronyd; do
	[[ -e ${target}/etc/runlevels/default/${svc} ]] ||
		ln -s "/etc/init.d/${svc}" "${overlay}/etc/runlevels/default/${svc}"
done

# --- 3. initramfs ---------------------------------------------------------------------
msg "initramfs (dracut dmsquash-live yoicore-live)"
mods=${target}/usr/lib/dracut/modules.d/90yoicore-live
mkdir -p "${iso}/boot" "${mods}" "${target}/var/tmp/yoicore-live"
cp -a "${top}/pipeline/dracut/90yoicore-live/." "${mods}/"
cp -a "${overlay}/." "${target}/var/tmp/yoicore-live/"
mount_kernfs "${target}"
CHROOT_DIR=${target} in_chroot -c "YOICORE_LIVE_OVERLAY=/var/tmp/yoicore-live dracut --force \
	--no-hostonly --add 'dmsquash-live yoicore-live' --omit 'plymouth' --compress zstd \
	--kver ${kver} /var/tmp/initrd-live.img"
umount_kernfs "${target}"
mv "${target}/var/tmp/initrd-live.img" "${iso}/boot/initrd.img"
rm -rf "${mods}"
cp "${target}/boot/vmlinuz-${kver}" "${iso}/boot/vmlinuz" 2>/dev/null ||
	cp "${target}/usr/lib/modules/${kver}/vmlinuz" "${iso}/boot/vmlinuz"

# --- 4. squashfs ------------------------------------------------------------------------
msg "squashfs"
mkdir -p "${iso}/yoicore"
rm -rf "${target:?}"/var/tmp/* "${target:?}"/var/cache/{distfiles,binpkgs,yoi}/* "${target:?}/var/cache/edb/dep/var" "${target:?}/etc/resolv.conf"
# D-Bus makes one at the first start: each computer needs its own.
rm -f "${target:?}/etc/machine-id"
# Copies of the same kernel, from its scripts running twice: GRUB would list it twice.
rm -f "${target:?}"/boot/*.old
mksquashfs "${target}" "${iso}/yoicore/yoicore-rootfs.squashfs" -comp zstd -Xcompression-level 19 \
	-noappend -quiet

# Size of each part of the medium (C54: the ISO must fit a GitHub release asset).
msg "medium sizes"
du -sh "${iso}/yoicore/yoicore-rootfs.squashfs" "${iso}/boot"
msg "largest directories of the system tree"
du -x -d 3 -m "${target}" 2>/dev/null | sort -rn | sed -n '2,16p'

# --- 5. payload checksums, ISO -------------------------------------------------------
sign() { # file -> file.asc with the S-iso subkey
	gpg --batch --yes --local-user "${YOI_ISO_KEY}!" --armor --detach-sign --output "$1.asc" "$1"
}
msg "payload checksums"
(cd "${iso}/yoicore" && sha256sum yoicore-rootfs.squashfs > SHA256SUMS)
if [[ -n ${YOI_ISO_KEY:-} ]]; then
	sign "${iso}/yoicore/SHA256SUMS"
else
	warn "YOI_ISO_KEY unset: unsigned build (checksums only)"
fi

msg "iso"
mkdir -p "${iso}/boot/grub"
# Menu and theme: branding/grub (same files as app-misc/yoicore-branding).
mkdir -p "${iso}/boot/grub/themes/yoicore"
cp "${top}"/branding/grub/{theme.txt,*.png,*.pf2} "${iso}/boot/grub/themes/yoicore/"
sed "s/@LABEL@/${label}/g" "${top}/branding/grub/grub-live.cfg" > "${iso}/boot/grub/grub.cfg"
mkdir -p "${OUT}"
grub-mkrescue --output="${OUT}/${iso_name}" "${iso}" -- -volid "${label}"

# --- 6. release checksums -------------------------------------------------------------
(cd "${OUT}" && sha256sum "${iso_name}" > SHA256SUMS)
if [[ -n ${YOI_ISO_KEY:-} ]]; then
	sign "${OUT}/SHA256SUMS"
fi
ls -l "${OUT}"
