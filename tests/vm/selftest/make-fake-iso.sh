#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Harness self-test: build a tiny stand-in for the live ISO (any x86_64
# kernel + a busybox initramfs) with the same contract as the real one:
#   - grub-mkrescue hybrid image, volume label YOICORE, serial console;
#   - without fw_cfg answers: prints "yoicore-live login:" on ttyS0 and waits;
#   - with answers in fw_cfg opt/yoicore/answers: checks they carry a
#     [disk] section and an SSH key, prints YOICORE-INSTALL: OK|FAILED on
#     ttyS0, then powers off.
# This tests tests/vm/boot-iso.sh and the install phase of e2e-install.sh
# (--install-only) on hosts that cannot build the real ISO. It proves
# nothing about the distribution itself.
#
# Usage: tests/vm/selftest/make-fake-iso.sh KERNEL FW_CFG_KO OUT.iso [fail]
#   FW_CFG_KO  uncompressed qemu_fw_cfg.ko matching KERNEL ("builtin" if built in)
#   fail       the image always reports YOICORE-INSTALL: FAILED (negative test)
# Needs: busybox (static), grub-mkrescue with i386-pc and x86_64-efi, xorriso, mtools, cpio.
set -euo pipefail

[[ $# -eq 3 || $# -eq 4 ]] || { echo "usage: $0 KERNEL FW_CFG_KO OUT.iso [fail]" >&2; exit 2; }
kernel=$1 fwko=$2 out=$3 mode=${4:-ok}
for t in busybox grub-mkrescue xorriso mformat cpio gzip; do
	command -v "${t}" >/dev/null || { echo "missing ${t}" >&2; exit 1; }
done
work=$(mktemp -d)
trap 'rm -rf "${work}"' EXIT

root=${work}/initramfs
mkdir -p "${root}"/{bin,dev,proc,sys,run}
cp "$(command -v busybox)" "${root}/bin/busybox"
[[ ${fwko} == builtin ]] || cp "${fwko}" "${root}/qemu_fw_cfg.ko"
[[ ${mode} == fail ]] && touch "${root}/force-fail"
cat > "${root}/init" <<'INIT'
#!/bin/busybox sh
/bin/busybox --install -s /bin
mount -t proc proc /proc; mount -t sysfs sysfs /sys; mount -t devtmpfs dev /dev
[ -f /qemu_fw_cfg.ko ] && insmod /qemu_fw_cfg.ko
echo "yoiCore-linux harness self-test image (not the real live system)" >/dev/ttyS0
fw=/sys/firmware/qemu_fw_cfg/by_name/opt/yoicore/answers/raw
if [ -r "$fw" ]; then
	cp "$fw" /run/answers.toml
	if [ ! -e /force-fail ] && grep -q '^\[disk\]' /run/answers.toml &&
		grep -q 'ssh-ed25519 ' /run/answers.toml; then
		echo "fake install: $(grep '^filesystem' /run/answers.toml)" >/dev/ttyS0
		echo "YOICORE-INSTALL: OK" >/dev/ttyS0
	else
		echo "YOICORE-INSTALL: FAILED" >/dev/ttyS0
	fi
	sync; poweroff -f
fi
printf '\nyoicore-live login: ' >/dev/ttyS0
exec sleep 2147483647
INIT
chmod 0755 "${root}/init"
mkdir -p "${work}/iso/boot/grub"
(cd "${root}" && find . | cpio -o -H newc --quiet | gzip -9) >"${work}/iso/boot/initrd.img"
cp "${kernel}" "${work}/iso/boot/vmlinuz"
cat > "${work}/iso/boot/grub/grub.cfg" <<'CFG'
serial --unit=0 --speed=115200
terminal_input console serial
terminal_output console serial
set timeout=1
menuentry "yoiCore-linux harness self-test" {
	linux /boot/vmlinuz console=ttyS0,115200 quiet
	initrd /boot/initrd.img
}
CFG
grub-mkrescue --output="${out}" "${work}/iso" -- -volid YOICORE 2>/dev/null
echo "wrote ${out}"
