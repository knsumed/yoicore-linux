#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# E2E-3, reference set through `yoi` (test plan §5, roadmap J5.3).
#
# Boots a system installed by `tests/vm/e2e-install.sh --keep`, points it at
# a binhost and a repository snapshot served from this host, then:
#   1. for each atom of @yoicore-reference (the @system line excluded, it is
#      already installed): `yoi install --yes`, check `qlist -I`, then
#      `yoi remove --yes`;
#   2. for each atom of @yoicore-pilot: `yoi install --yes --source`.
#
# Inputs:
#   --disk FILE     installed disk (default work/vm/install-ext4-bios.qcow2)
#   --firmware F    bios|uefi, as it was installed (default from the file name)
#   --binhost DIR   PKGDIR with signed GPKGs and its Packages index
#                   (pipeline/build.sh output; `emaint binhost --fix` once)
#   --repo DIR      signed snapshot from pipeline/snapshot.sh
#   --only-binary   skip step 2 (source builds take hours)
#   --keep          keep the disk afterwards (default: deleted, mandatory cleanup)
#
# Pass: 100 % of the atoms install (and are removed), 0 signature errors in
# the emerge output. Logs: work/vm/e2e-packages/<atom>.log, results in
# work/vm/e2e-packages/results.csv.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

disk=${VM_WORK}/install-ext4-bios.qcow2 firmware='' binhost='' repo='' only_binary=0 keep=0
while (($#)); do
	case $1 in
	--disk) disk=$2; shift 2 ;;
	--firmware) firmware=$2; shift 2 ;;
	--binhost) binhost=$2; shift 2 ;;
	--repo) repo=$2; shift 2 ;;
	--only-binary) only_binary=1; shift ;;
	--keep) keep=1; shift ;;
	-h | --help) sed -n '5,26p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
	*) vm_die "unknown argument $1 (see --help)" ;;
	esac
done
[[ -f ${disk} ]] || vm_die "no installed disk ${disk}: run tests/vm/e2e-install.sh --keep first"
[[ -f ${binhost}/Packages ]] || vm_die "--binhost DIR must contain a Packages index"
[[ -f ${repo}/metadata/timestamp.chk ]] || vm_die "--repo DIR must be a snapshot from pipeline/snapshot.sh"
if [[ -z ${firmware} ]]; then
	[[ ${disk} == *uefi* ]] && firmware=uefi || firmware=bios
fi

sets=${VM_TOP}/repo/yoicore/sets
mapfile -t reference < <(grep -Ev '^\s*(#|@|$)' "${sets}/yoicore-reference")
mapfile -t pilot < <(grep -Ev '^\s*(#|@|$)' "${sets}/yoicore-pilot")
out=${VM_WORK}/e2e-packages
mkdir -p "${out}"
results=${out}/results.csv
echo "atom,mode,result,seconds" >"${results}"
key=${VM_WORK}/e2e_ed25519
[[ -f ${key} ]] || vm_die "missing ${key} (created by e2e-install.sh)"

# --- host side: binhost over HTTP (the guest sees the host as 10.0.2.2) -------
http_port=$(vm_free_port)
python3 -m http.server --bind 127.0.0.1 --directory "${binhost}" "${http_port}" \
	>"${out}/http.log" 2>&1 &
http_pid=$!
port=$(vm_free_port) pidf=${VM_WORK}/e2e-packages.pid qpid=''
# shellcheck disable=SC2317 # called by the EXIT trap
cleanup() {
	kill "${http_pid}" 2>/dev/null || true
	if [[ -n ${qpid} ]]; then kill "${qpid}" 2>/dev/null || true; fi
	if ((keep == 0)); then rm -f "${disk}" "${disk%.qcow2}.vars.fd"; fi
}
trap cleanup EXIT

# --- boot the installed system ------------------------------------------------
fwargs=''
if [[ ${firmware} == uefi ]]; then
	vars=${disk%.qcow2}.vars.fd
	[[ -f ${vars} ]] || vm_die "missing ${vars} (kept by e2e-install.sh --keep)"
	read -r code _ <<<"$(vm_find_ovmf)"
	fwargs="-drive if=pflash,format=raw,readonly=on,file=${code} -drive if=pflash,format=raw,file=${vars}"
fi
# shellcheck disable=SC2046,SC2086 # argument lists printed by the helpers
qemu-system-x86_64 -name yoicore-e2e-packages -machine q35 $(vm_accel_args) \
	-smp "${VM_CPUS}" -m "${VM_RAM}" ${fwargs} $(vm_disk_args "${disk}") -boot c \
	-netdev user,id=n0,hostfwd=tcp:127.0.0.1:"${port}"-:22 -device virtio-net-pci,netdev=n0 \
	-display none -serial file:"${out}/serial.log" -daemonize -pidfile "${pidf}"
qpid=$(cat "${pidf}")
vm_wait_ssh "${port}" "${key}" tester "$(vm_timeout 300)" || vm_die "installed system did not come up"
guest() { vm_ssh "${port}" "${key}" tester "$@"; }

# Throwaway VM: passwordless sudo for the test user, then the snapshot and binhost.
guest "echo yoicore-test | sudo -S -p '' sh -c 'echo \"tester ALL=(ALL) NOPASSWD: ALL\" > /etc/sudoers.d/99-e2e && chmod 0440 /etc/sudoers.d/99-e2e'"
vm_msg "copying the repository snapshot"
tar -C "${repo}" -cf - . | guest "sudo rm -rf /var/db/repos/yoicore && sudo mkdir -p /var/db/repos/yoicore && sudo tar -C /var/db/repos/yoicore -xf -"
# One local binhost: drop the other shards ([yoicore-2] ...), point [yoicore] at it.
guest "sudo sed -i -e '/^\[yoicore-/,\$d' -e 's|^sync-uri.*|sync-uri = http://10.0.2.2:${http_port}/|' /etc/portage/binrepos.conf/yoicore.conf"

# One yoi call per atom; records the result line and keeps the log.
yoi_step() { # mode atom yoi-args...
	local mode=$1 atom=$2 t=${SECONDS} log result=PASS
	shift 2
	log=${out}/${atom//\//_}.${mode}.log
	guest "sudo yoi $* ${atom}" >"${log}" 2>&1 || result=FAIL
	if [[ ${mode} != remove && ${result} == PASS ]]; then
		[[ -n $(guest "qlist -IC ${atom}") ]] || result=FAIL
	fi
	echo "${atom},${mode},${result},$((SECONDS - t))" >>"${results}"
	vm_msg "$(printf '%-28s %-7s %s' "${atom}" "${mode}" "${result}")"
	[[ ${result} == PASS ]]
}

rc=0
for atom in "${reference[@]}"; do
	if yoi_step binary "${atom}" install --yes; then
		yoi_step remove "${atom}" remove --yes || rc=1
	else
		rc=1
	fi
done
if ((only_binary == 0)); then
	for atom in "${pilot[@]}"; do
		yoi_step source "${atom}" install --yes --source || rc=1
	done
fi
guest "sudo poweroff" || true

sig_errors=$(cat "${out}"/*.log | grep -Eic 'signature.*(bad|fail|invalid|missing)|gpg.*error' || true)
total=$(($(wc -l <"${results}") - 1))
passed=$(grep -c ',PASS,' "${results}" || true)
vm_msg "${passed}/${total} steps passed, ${sig_errors} signature errors (results: ${results})"
((sig_errors == 0)) || rc=1
exit "${rc}"
