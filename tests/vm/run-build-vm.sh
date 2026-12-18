#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Start the `build` VM in the background: 4 vCPU / 8 GB by default
# (VM_CPUS, VM_RAM), 60 GB disk with discard=unmap, SSH on 127.0.0.1:2222,
# serial console in work/vm/build.serial.log.
#
# Usage: tests/vm/run-build-vm.sh [--stop]
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

pidfile=${VM_WORK}/build.pid
if [[ ${1:-} == --stop ]]; then
	[[ -f ${pidfile} ]] && kill "$(cat "${pidfile}")" && rm -f "${pidfile}"
	exit 0
fi
[[ -f ${pidfile} ]] && kill -0 "$(cat "${pidfile}")" 2>/dev/null && { vm_msg "already running"; exit 0; }

# shellcheck disable=SC2046 # the helpers print argument lists
qemu-system-x86_64 -name yoicore-build -machine q35 $(vm_accel_args) \
	-smp "${VM_CPUS}" -m "${VM_RAM}" \
	$(vm_disk_args "${VM_WORK}/build.qcow2") \
	-drive file="${VM_WORK}/seed.iso",if=virtio,format=raw,readonly=on \
	-netdev user,id=n0,hostfwd=tcp:127.0.0.1:2222-:22 -device virtio-net-pci,netdev=n0 \
	-display none -serial file:"${VM_WORK}/build.serial.log" \
	-daemonize -pidfile "${pidfile}"
vm_wait_ssh 2222 "${VM_WORK}/builder_ed25519" builder 600
vm_msg "build VM up: ssh -p 2222 -i ${VM_WORK}/builder_ed25519 builder@127.0.0.1"
