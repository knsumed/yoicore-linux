# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Shared helpers for the QEMU test harness (test plan §5, architecture §13).
# Sourced by tests/vm/*.sh; not executable on its own.
# shellcheck shell=bash

VM_TOP=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
VM_WORK=${VM_WORK:-${VM_TOP}/work/vm}
VM_CPUS=${VM_CPUS:-4}
VM_RAM=${VM_RAM:-8G}
mkdir -p "${VM_WORK}"

vm_msg() { printf '\033[1;34m[vm]\033[0m %s\n' "$*"; }
vm_die() { printf '\033[1;31m[vm] %s\033[0m\n' "$*" >&2; exit 1; }

# KVM when available, TCG otherwise (much slower; fine for boot tests only).
vm_accel_args() {
	if [[ -w /dev/kvm ]]; then
		echo "-accel kvm -cpu host"
	else
		echo "-accel tcg -cpu max"
	fi
}

# OVMF firmware: prints "CODE VARS" paths, or nothing when absent.
vm_find_ovmf() {
	local code vars
	for code in /usr/share/OVMF/OVMF_CODE_4M.fd /usr/share/OVMF/OVMF_CODE.fd \
		/usr/share/edk2/x64/OVMF_CODE.4m.fd /usr/share/edk2-ovmf/x64/OVMF_CODE.fd \
		/usr/share/qemu/edk2-x86_64-code.fd; do
		[[ -f ${code} ]] || continue
		vars=${code/CODE/VARS}
		[[ ${code} == */edk2-x86_64-code.fd ]] && vars=/usr/share/qemu/edk2-i386-vars.fd
		[[ -f ${vars} ]] && { echo "${code} ${vars}"; return 0; }
	done
	return 1
}

# Firmware arguments for "bios" or "uefi"; per-run copy of the UEFI variables.
vm_firmware_args() { # mode run-name
	[[ $1 == bios ]] && return 0
	local ovmf code vars
	ovmf=$(vm_find_ovmf) || vm_die "UEFI requested but OVMF is not installed"
	read -r code vars <<<"${ovmf}"
	cp "${vars}" "${VM_WORK}/$2.vars.fd"
	echo "-drive if=pflash,format=raw,readonly=on,file=${code}" \
	     "-drive if=pflash,format=raw,file=${VM_WORK}/$2.vars.fd"
}

# Disk with TRIM passed through to the qcow2 (T5: keeps the thin image thin).
vm_disk_args() { # file
	echo "-drive file=$1,if=virtio,format=qcow2,discard=unmap,detect-zeroes=unmap,cache=unsafe"
}

# Wait until PATTERN appears in LOG; fail after TIMEOUT seconds or when the
# QEMU process PID exits first (unless EXIT_OK=1, for an expected poweroff).
vm_wait_serial() { # log pattern timeout pid
	local log=$1 pattern=$2 timeout=$3 pid=${4:-} t=0
	while ((t < timeout)); do
		if [[ -f ${log} ]] && grep -qa -- "${pattern}" "${log}"; then
			return 0
		fi
		if [[ -n ${pid} ]] && ! kill -0 "${pid}" 2>/dev/null; then
			grep -qa -- "${pattern}" "${log}" && return 0
			vm_msg "QEMU exited before '${pattern}' appeared"
			return 1
		fi
		sleep 2
		((t += 2))
	done
	vm_msg "timeout (${timeout}s) waiting for '${pattern}'; last lines of ${log}:"
	tail -n 20 "${log}" >&2 || true
	return 1
}

# Wait for QEMU to exit by itself (guest poweroff).
vm_wait_exit() { # pid timeout
	local t=0
	while kill -0 "$1" 2>/dev/null; do
		((t >= $2)) && { kill "$1"; vm_msg "guest did not power off in $2 s"; return 1; }
		sleep 2
		((t += 2))
	done
}

# SSH into a guest whose port 22 is forwarded to 127.0.0.1:PORT.  With
# VM_SSH_CONTROL (a socket path) every command shares one login.
vm_ssh() { # port key user cmd...
	local port=$1 key=$2 user=$3
	shift 3
	# A command or a machine that hangs ends the test, not the whole job.
	timeout "${VM_SSH_TIMEOUT:-0}" ssh -p "${port}" -i "${key}" -o ServerAliveInterval=30 -o ServerAliveCountMax=10 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
		-o LogLevel=ERROR -o ConnectTimeout=10 -o BatchMode=yes \
		-o ControlMaster=auto -o ControlPersist=yes -o ControlPath="${VM_SSH_CONTROL:-none}" "${user}@127.0.0.1" "$@"
}

vm_wait_ssh() { # port key user timeout
	local t=0
	until vm_ssh "$1" "$2" "$3" true 2>/dev/null; do
		((t >= $4)) && { vm_msg "no SSH on port $1 after $4 s"; return 1; }
		sleep 5
		((t += 5))
	done
}

# Size of a qcow2 on the host (bytes actually allocated), for the 60 GB gate.
vm_actual_size() { # file
	qemu-img info -U --output=json "$1" | python3 -c 'import json,sys; print(json.load(sys.stdin)["actual-size"])'
}

# Timeouts in the test plan assume KVM. Under TCG (no /dev/kvm) they are
# multiplied by VM_TCG_FACTOR (default 6) so slow hosts still finish.
vm_timeout() { # seconds-with-kvm
	if [[ -w /dev/kvm ]]; then
		echo "$1"
	else
		echo $(($1 * ${VM_TCG_FACTOR:-6}))
	fi
}

# Volume label of an ISO image (empty when unreadable).
vm_iso_label() { # iso
	command -v xorriso >/dev/null || vm_die "missing xorriso"
	xorriso -indev "$1" -pvd_info 2>/dev/null | sed -n 's/^Volume Id *: *//p' | tr -d ' '
}

# A free TCP port on 127.0.0.1, for the SSH port a test VM forwards.
vm_free_port() {
	python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])'
}

# Send the lines of stdin to a QEMU monitor socket.  "sendkey q" presses the
# key that is q on a US keyboard; the guest's layout decides what it types.
vm_monitor() { # socket
	python3 -c 'import socket, sys, time
s = socket.socket(socket.AF_UNIX)
s.connect(sys.argv[1])
for line in sys.stdin:
    s.sendall(line.encode())
    time.sleep(0.3)' "$1"
}
