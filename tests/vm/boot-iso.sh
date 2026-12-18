#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Boot test of the live ISO (roadmap J4.2, test plan I-ISO-1): the image has
# the YOICORE volume label, then boots with no disk attached and reaches a
# login prompt on the serial console, once with SeaBIOS and once with OVMF.
#
# Usage: tests/vm/boot-iso.sh [--firmware bios|uefi|both] [--timeout S] ISO
#   --firmware  default both (uefi is skipped with a warning without OVMF)
#   --timeout   seconds to reach "login:" with KVM (default 180, scaled ×6 under TCG)
# Output: work/vm/boot-iso-<fw>.serial.log; exit 0 when every boot passed.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

fw_list=(bios uefi) timeout=180 iso=
while (($#)); do
	case $1 in
	--firmware) [[ $2 == both ]] && fw_list=(bios uefi) || fw_list=("$2"); shift 2 ;;
	--timeout) timeout=$2; shift 2 ;;
	-h | --help) sed -n '5,13p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
	*) iso=$1; shift ;;
	esac
done
[[ -f ${iso} ]] || vm_die "usage: $0 [--firmware bios|uefi|both] ISO"
command -v qemu-system-x86_64 >/dev/null || vm_die "missing qemu-system-x86_64"

label=$(vm_iso_label "${iso}")
[[ ${label} == YOICORE ]] || vm_die "volume label is '${label}', expected YOICORE"
vm_msg "volume label YOICORE: ok"

limit=$(vm_timeout "${timeout}")
rc=0
for fw in "${fw_list[@]}"; do
	if [[ ${fw} == uefi ]] && ! vm_find_ovmf >/dev/null; then
		vm_msg "uefi: SKIPPED (OVMF not installed)"
		continue
	fi
	log=${VM_WORK}/boot-iso-${fw}.serial.log pid=${VM_WORK}/boot-iso-${fw}.pid
	rm -f "${log}"
	start=${SECONDS}
	# shellcheck disable=SC2046 # the helpers print argument lists
	qemu-system-x86_64 -name "yoicore-boot-${fw}" -machine q35 $(vm_accel_args) \
		-smp 2 -m 2G $(vm_firmware_args "${fw}" "boot-iso-${fw}") \
		-cdrom "${iso}" -boot d -nic user,model=virtio-net-pci \
		-display none -serial file:"${log}" -no-reboot \
		-daemonize -pidfile "${pid}"
	qpid=$(cat "${pid}")
	if vm_wait_serial "${log}" "login:" "${limit}" "${qpid}"; then
		vm_msg "${fw}: login prompt after $((SECONDS - start)) s (limit ${limit} s): PASS"
	else
		vm_msg "${fw}: FAIL (see ${log})"
		rc=1
	fi
	kill "${qpid}" 2>/dev/null || true
	rm -f "${pid}" "${VM_WORK}/boot-iso-${fw}.vars.fd"
done
exit "${rc}"
