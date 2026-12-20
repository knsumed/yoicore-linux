#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Build the hybrid live ISO (architecture §11, roadmap J4).
#
#   1. target  stage3 + kernel + initramfs tools, from binpkgs only
#              -> yoicore-rootfs.tar.zst (what the installer unpacks)
#   2. live    target + yoi-installer + live settings (autologin, no root
#              password, /run/yoicore link to the ISO payload)
#   3. initrd  dracut --no-hostonly with dmsquash-live, from the live tree
#   4. squash  live tree -> LiveOS/squashfs.img (zstd)
#   5. iso     payload checksums signed first, then grub-mkrescue (BIOS + UEFI, hybrid MBR/GPT), volume YOICORE
#   6. sign    SHA256SUMS (+ .asc with the S-iso subkey): one inside the ISO
#              for the installer, one next to the ISO for downloads
#
# Requirements on the build machine: squashfs-tools, libisoburn (xorriso),
# mtools, grub (efi-64 + pc platforms), dracut, gnupg; binpkgs of
# sys-kernel/vanilla-kernel, sys-kernel/dracut, sys-kernel/installkernel,
# app-misc/yoicore-branding, app-admin/yoi-installer and sys-fs/lvm2 in PKGDIR
# (built by pipeline/build.sh).
#
# Environment:
#   STAGE3        stage3 tarball (required)
#   PKGDIR        binpkgs to install from (default /var/cache/binpkgs)
#   YOI_ISO_KEY   S-iso subkey fingerprint; unset = unsigned (test builds)
#   YOI_ISO_DESKTOP  1: put the binpkgs on the medium for the installer's
#                 "Desktop: advina" (C51); 0 (default): base system only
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
target=${WORK}/target live=${WORK}/live iso=${WORK}/iso

require_root
for t in mksquashfs grub-mkrescue xorriso mformat zstd; do
	command -v "${t}" >/dev/null || die "missing ${t} on the build machine"
done

cleanup() {
	local r
	for r in "${target}" "${live}"; do
		[[ -d ${r} ]] || continue
		mountpoint -q "${r}/var/cache/binpkgs" && umount "${r}/var/cache/binpkgs"
		umount_kernfs "${r}" || true
	done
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

# --- 1. target rootfs -----------------------------------------------------------
msg "target rootfs"
unpack_stage3 "${target}"
mkdir -p "${target}/etc/portage/package.use"
echo "sys-kernel/installkernel dracut grub" > "${target}/etc/portage/package.use/iso-kernel"
# installkernel refuses to run dracut in a chroot without a kernel command
# line; GRUB passes the real one at boot.  Override its check while building
# (the documented way), and drop the override before packing the tree.
chroot_ok=etc/kernel/preinst.d/05-check-chroot.install
mkdir -p "${target}/${chroot_ok%/*}"
touch "${target}/${chroot_ok}"
# openssh: the installer enables sshd when the answers carry SSH keys
# (used by the E2E tests to log into the installed system).
# yoicore-branding: the installer points GRUB_THEME at its GRUB theme.
# openpgp-keys-yoicore: the public key and Portage's verify keyring
# (/etc/portage/gnupg), once the maintainer has exported the key.
keys=()
compgen -G "${top}/repo/yoicore/sec-keys/openpgp-keys-yoicore/files/*.asc" >/dev/null &&
	keys=(sec-keys/openpgp-keys-yoicore)
emerge_binary "${target}" sys-kernel/installkernel sys-kernel/dracut sys-kernel/vanilla-kernel \
	net-misc/openssh app-misc/yoicore-branding sys-kernel/linux-firmware sys-firmware/intel-microcode \
	"${keys[@]}"
kver=$(find "${target}/lib/modules" -mindepth 1 -maxdepth 1 -printf '%f\n' | sort -V | tail -1)
[[ -n ${kver} ]] || die "no kernel modules in the target tree"
rm -rf "${target}"/var/tmp/* "${target}"/var/cache/distfiles/* "${target}/etc/resolv.conf" \
	"${target:?}/${chroot_ok}"
mkdir -p "${iso}/yoicore"
tar --create --numeric-owner --xattrs --xattrs-include='*.*' --acls \
	--directory "${target}" . | zstd -T0 -19 -q -o "${iso}/yoicore/yoicore-rootfs.tar.zst"

# --- 2. live tree -------------------------------------------------------------------
msg "live tree"
rm -rf "${live}"
cp -a "${target}" "${live}"
# lvm2: dmsetup, needed by the dm module that dracut's dmsquash-live uses.
emerge_binary "${live}" app-admin/yoi-installer sys-fs/lvm2
echo "yoicore-live" > "${live}/etc/hostname"
printf 'hostname="yoicore-live"\n' > "${live}/etc/conf.d/hostname"
# root without password on the live medium only (never on installed systems:
# the installer locks root, architecture §12).
sed -i 's|^root:[^:]*:|root::|' "${live}/etc/shadow"
# Autologin on tty1, then start the installer.
sed -i 's|^c1:.*|c1:12345:respawn:/sbin/agetty --autologin root --noclear 38400 tty1 linux|' \
	"${live}/etc/inittab"
# Terminal logo (gray), shown before the installer starts.
install -D -m 0644 "${top}/branding/yoi-ascii.ans" "${live}/usr/share/yoicore/logo.ans"
cat > "${live}/root/.bash_profile" <<'EOF'
if [[ $(tty) == /dev/tty1 && -z ${YOI_NO_INSTALLER:-} ]]; then
	cat /usr/share/yoicore/logo.ans 2>/dev/null
	echo "yoiCore-linux live. Starting the installer (Ctrl-C for a shell)..."
	sleep 2 && yoi-installer
fi
EOF
# dmsquash-live mounts the ISO at /run/initramfs/live; the installer reads
# /run/yoicore (installer/yoi_installer/plan.py).
cat > "${live}/etc/local.d/10-yoicore-payload.start" <<'EOF'
#!/bin/sh
ln -sfn /run/initramfs/live/yoicore /run/yoicore
gpg --batch --quiet --import /usr/share/openpgp-keys/yoicore.asc
# Unattended install (test plan E2E-2): answers given by QEMU with
#   -fw_cfg name=opt/yoicore/answers,file=answers.toml
# The result goes to the serial console, then the machine powers off.
fw=/sys/firmware/qemu_fw_cfg/by_name/opt/yoicore/answers/raw
modprobe qemu_fw_cfg 2>/dev/null
if [ -r "$fw" ]; then
	cp "$fw" /run/yoicore-answers.toml
	if yoi-installer --answers /run/yoicore-answers.toml --yes >/dev/ttyS0 2>&1; then
		echo "YOICORE-INSTALL: OK" >/dev/ttyS0
	else
		echo "YOICORE-INSTALL: FAILED" >/dev/ttyS0
		cat /var/log/yoi-installer.log >/dev/ttyS0
	fi
	poweroff
fi
EOF
chmod 0755 "${live}/etc/local.d/10-yoicore-payload.start"
# Serial login prompt (tests), next to the tty1 autologin.
echo 's0:12345:respawn:/sbin/agetty -L 115200 ttyS0 vt100' >> "${live}/etc/inittab"
CHROOT_DIR=${live} in_chroot -c "rc-update add local default && rc-update add dhcpcd default"

# --- 3. initramfs ---------------------------------------------------------------------
msg "initramfs (dracut dmsquash-live)"
mkdir -p "${iso}/boot"
mount_kernfs "${live}"
CHROOT_DIR=${live} in_chroot -c "dracut --force --no-hostonly --add 'dmsquash-live' \
	--omit 'plymouth' --compress zstd --kver ${kver} /boot/initrd-live.img"
umount_kernfs "${live}"
mv "${live}/boot/initrd-live.img" "${iso}/boot/initrd.img"
cp "${live}/boot/vmlinuz-${kver}" "${iso}/boot/vmlinuz" 2>/dev/null ||
	cp "${live}/usr/lib/modules/${kver}/vmlinuz" "${iso}/boot/vmlinuz"

# --- 4. squashfs ------------------------------------------------------------------------
msg "squashfs"
mkdir -p "${iso}/LiveOS"
rm -rf "${live}"/var/tmp/* "${live}"/var/cache/{distfiles,binpkgs}/* "${live}/etc/resolv.conf"
mksquashfs "${live}" "${iso}/LiveOS/squashfs.img" -comp zstd -Xcompression-level 19 \
	-noappend -quiet -e boot/initrd-live.img

# --- 4b. desktop binpkgs (architecture C51) --------------------------------------------
# With YOI_ISO_DESKTOP=1 the binpkgs the installer's "Desktop: advina" needs go
# onto the medium, with their own Packages index: only those that
# `emerge --usepkgonly @yoicore-desktop` merges into the target tree (no build-only
# packages, nothing the rootfs already has).  The dry run also proves that the
# set resolves from binpkgs alone.
if [[ ${YOI_ISO_DESKTOP:-0} == 1 ]]; then
	[[ -f ${PKGDIR}/Packages ]] || die "YOI_ISO_DESKTOP=1 but ${PKGDIR}/Packages is missing"
	msg "desktop binpkgs on the medium"
	sel=${iso}/yoicore/binpkgs
	mkdir -p "${sel}" "${target}/var/cache/binpkgs"
	mount --bind "${PKGDIR}" "${target}/var/cache/binpkgs"
	mount_kernfs "${target}"
	unsigned=""
	[[ -n ${YOI_ISO_KEY:-} ]] || unsigned='FEATURES="-binpkg-request-signature"'
	CHROOT_DIR=${target} in_chroot -c "${unsigned} emerge --usepkgonly --getbinpkg=n --noreplace \
		--pretend --quiet --color=n @yoicore-desktop" > "${WORK}/desktop-binpkgs.txt"
	umount "${target}/var/cache/binpkgs"
	# "[binary   N    ] cat/pf::repo  USE=..." -> cat/pf
	sed -n 's/^\[binary[^]]*\] \([^ :]*\).*/\1/p' "${WORK}/desktop-binpkgs.txt" > "${WORK}/desktop-cpv.txt"
	[[ -s ${WORK}/desktop-cpv.txt ]] || die "no binpkg selected for @yoicore-desktop"
	while read -r cpv; do
		cat=${cpv%%/*} pf=${cpv#*/}
		# cat/pf-BUILDID (binpkg-multi-instance, as emerge prints it), else any
		# instance of cat/pf, else the single-instance layout.
		files=("${PKGDIR}/${cat}"/*/"${pf}".gpkg.tar)
		[[ -f ${files[0]} ]] ||
			files=("${PKGDIR}/${cat}"/*/"${pf}"-[0-9]*.gpkg.tar "${PKGDIR}/${cat}/${pf}.gpkg.tar")
		n=0
		for f in "${files[@]}"; do
			[[ -f ${f} ]] || continue
			install -D -m 0644 "${f}" "${sel}/${f#"${PKGDIR}/"}"
			n=$((n + 1))
		done
		((n)) || die "no binpkg file for ${cpv}"
	done < "${WORK}/desktop-cpv.txt"
	# New Packages index for the selection.
	mount --bind "${sel}" "${target}/var/cache/binpkgs"
	CHROOT_DIR=${target} in_chroot -c "${unsigned} PKGDIR=/var/cache/binpkgs emaint binhost --fix"
	umount "${target}/var/cache/binpkgs"
	umount_kernfs "${target}"
	[[ -f ${sel}/Packages ]] || die "no Packages index for the desktop binpkgs"
	msg "$(wc -l < "${WORK}/desktop-cpv.txt") desktop binpkgs selected"
fi

# Size of each part of the medium (the ISO must stay under 3 GB, C51).
msg "medium sizes"
du -sh "${iso}/yoicore/yoicore-rootfs.tar.zst" "${iso}/LiveOS/squashfs.img" "${iso}/boot" \
	"${iso}/yoicore/binpkgs" 2>/dev/null || true
if [[ -d ${iso}/yoicore/binpkgs ]]; then
	msg "largest desktop binpkgs"
	find "${iso}/yoicore/binpkgs" -name '*.gpkg.tar' -printf '%s %P\n' | sort -rn | head -15 |
		awk '{printf "%7.1f MB  %s\n", $1/1e6, $2}'
fi
msg "largest directories of the target tree"
du -x -d 3 -m "${target}" 2>/dev/null | sort -rn | sed -n '2,16p'

# --- 5. payload checksums, ISO -------------------------------------------------------
sign() { # file -> file.asc with the S-iso subkey
	gpg --batch --yes --local-user "${YOI_ISO_KEY}!" --armor --detach-sign --output "$1.asc" "$1"
}
msg "payload checksums"
(cd "${iso}/yoicore" && sha256sum yoicore-rootfs.tar.zst > SHA256SUMS)
if [[ -n ${YOI_ISO_KEY:-} ]]; then
	sign "${iso}/yoicore/SHA256SUMS"
else
	warn "YOI_ISO_KEY unset: unsigned build, the installer will refuse it"
fi

msg "iso"
mkdir -p "${iso}/boot/grub"
# Menu and theme: branding/grub (same files as app-misc/yoicore-branding).
mkdir -p "${iso}/boot/grub/themes/yoicore"
cp "${top}"/branding/grub/{theme.txt,*.png,*.pf2} "${iso}/boot/grub/themes/yoicore/"
sed "s/@LABEL@/${label}/g" "${top}/branding/grub/grub-live.cfg" > "${iso}/boot/grub/grub.cfg"
mkdir -p "${OUT}"
grub-mkrescue --output="${OUT}/${iso_name}" "${iso}" -- -volid "${label}"
cp "${iso}/yoicore/yoicore-rootfs.tar.zst" "${OUT}/yoicore-rootfs-${date}.tar.zst"

# --- 6. release checksums -------------------------------------------------------------
(cd "${OUT}" && sha256sum "${iso_name}" "yoicore-rootfs-${date}.tar.zst" > SHA256SUMS)
if [[ -n ${YOI_ISO_KEY:-} ]]; then
	sign "${OUT}/SHA256SUMS"
fi
ls -l "${OUT}"
