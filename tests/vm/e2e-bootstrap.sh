#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# E2E-1, LFS bootstrap in the 60 GB build VM (test plan §5, roadmap J1-J2).
# Drives the VM started by tests/vm/run-build-vm.sh over SSH:
#
#   sync      copy this working tree (without .git and work/) to ~/yoicore
#   prereq    host prerequisites (bootstrap/check-host.sh): on a yoiCore host
#             with `yoi install`; on the seed host (first bootstrap only) they
#             come with the VM (create-build-vm.sh) and this phase only checks.
#             No foreign package manager is ever called from here.
#   check     bootstrap/check-host.sh
#   stage0    bootstrap/build-stage0.sh          (LFS chapters 5-7)
#   stage3    bootstrap/stage0-to-stage3.sh      (Portage, @system, LLVM, pack)
#
# pipeline/measure.sh samples the guest disk every 30 s during the whole run.
# Each long phase runs detached in the guest (setsid + nohup), so a dropped
# SSH connection does not kill it; this script polls its exit code. The
# bootstrap scripts are stamp-based: re-running resumes where it stopped.
#
# Pass: stage3 tarball exists, every phase exits 0, peak guest disk usage
# <= 54 GB, build.qcow2 allocated size <= 60 GB (architecture §13.1).
#
# Usage: tests/vm/e2e-bootstrap.sh [--only PHASE | --from PHASE] [--no-fetch]
#   --no-fetch  do not copy logs, CSV and stage3 back to work/vm/bootstrap-out
#   --print-host-atoms  print the yoi atoms of the host prerequisites and exit
# Environment: VM_EXTRA_CA=FILE installs a PEM CA bundle in the guest during
#   "sync" (hosts behind a TLS-intercepting proxy); VM_POLL poll interval (60 s).
# Duration: 10-20 h with KVM and 4 vCPU (estimate); far longer under TCG.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

PHASES=(sync prereq check stage0 stage3)
# Host prerequisites of the LFS book (chapter 2) as yoiCore packages.
HOST_ATOMS=(sys-devel/gcc sys-devel/binutils sys-devel/bison sys-apps/gawk sys-devel/m4
	dev-build/make sys-devel/patch sys-apps/texinfo dev-lang/python app-arch/xz-utils
	app-arch/zstd net-misc/curl net-misc/rsync)
PORT=${VM_SSH_PORT:-2222}
KEY=${VM_WORK}/builder_ed25519
GATE_PEAK_KIB=$((54 * 1000 * 1000 * 1000 / 1024))   # 54 GB
GATE_DISK_BYTES=$((60 * 1000 * 1000 * 1000))        # 60 GB
LFS_DIR=/mnt/lfs
CSV=/var/tmp/e2e-bootstrap.csv

only='' from='' fetch=1
while (($#)); do
	case $1 in
	--only) only=$2; shift 2 ;;
	--from) from=$2; shift 2 ;;
	--no-fetch) fetch=0; shift ;;
	--print-host-atoms) echo "${HOST_ATOMS[*]}"; exit 0 ;;
	-h | --help) sed -n '5,26p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
	*) vm_die "unknown argument $1 (see --help)" ;;
	esac
done
selected() { # phase
	if [[ -n ${only} ]]; then [[ $1 == "${only}" ]]; return; fi
	[[ -z ${from} ]] && return 0
	local p seen=0
	for p in "${PHASES[@]}"; do
		[[ ${p} == "${from}" ]] && seen=1
		[[ ${p} == "$1" ]] && return $((!seen))
	done
	return 1
}
for p in ${only} ${from}; do
	[[ " ${PHASES[*]} " == *" ${p} "* ]] || vm_die "unknown phase ${p} (${PHASES[*]})"
done

guest() { vm_ssh "${PORT}" "${KEY}" builder "$@"; }
guest true 2>/dev/null || vm_die "build VM not reachable on port ${PORT}: run tests/vm/run-build-vm.sh"

# Run CMD as root in the guest, detached; poll until it ends; return its code.
remote_run() { # name cmd
	local name=$1 cmd=$2 rc
	vm_msg "${name}: ${cmd}"
	guest "mkdir -p ~/e2e && rm -f ~/e2e/${name}.rc && cd ~/yoicore &&
		setsid nohup sudo bash -c 'set -o pipefail; { ${cmd}; } 2>&1 | tee ~builder/e2e/${name}.log; echo \${PIPESTATUS[0]} > ~builder/e2e/${name}.rc' \
		>/dev/null 2>&1 < /dev/null &"
	until rc=$(guest "cat ~/e2e/${name}.rc 2>/dev/null"); [[ -n ${rc} ]]; do
		sleep "${VM_POLL:-60}"
		guest "tail -n 1 ~/e2e/${name}.log 2>/dev/null" | sed "s/^/[${name}] /" || true
	done
	vm_msg "${name}: exit ${rc}"
	return "${rc}"
}

MPID=/var/tmp/e2e-measure.pid
# A pidfile, not pgrep -f: the SSH command line itself would match the pattern.
start_measure() {
	guest "if ! { [ -f ${MPID} ] && sudo kill -0 \$(cat ${MPID}) 2>/dev/null; }; then
		(cd ~/yoicore && exec sudo PORTAGE_TMPDIR=/var/tmp setsid pipeline/measure.sh ${CSV} 30) \
			>/dev/null 2>&1 </dev/null &
		echo \$! | sudo tee ${MPID} >/dev/null; fi"
}
stop_measure() { guest "[ -f ${MPID} ] && sudo kill \$(cat ${MPID}) && sudo rm -f ${MPID}" || true; }

rc=0 t0=${SECONDS}
if selected sync; then
	vm_msg "sync: working tree -> ~/yoicore"
	tar -C "${VM_TOP}" --exclude=./.git --exclude=./work --exclude='__pycache__' -cf - . |
		guest "mkdir -p ~/yoicore && tar -C ~/yoicore -xf -"
	if [[ -n ${VM_EXTRA_CA:-} ]]; then
		vm_msg "sync: extra CA ${VM_EXTRA_CA}"
		guest "sudo tee /usr/local/share/ca-certificates/yoicore-extra.crt >/dev/null &&
			sudo update-ca-certificates >/dev/null" <"${VM_EXTRA_CA}"
	fi
fi
if selected prereq; then
	if guest "command -v yoi" >/dev/null; then
		remote_run prereq "yoi install --yes ${HOST_ATOMS[*]} && ln -sf bash /bin/sh" || rc=1
	else
		vm_msg "prereq: seed host (no yoi): prerequisites come with the VM, checking only"
		guest "readlink -f /bin/sh | grep -q bash && command -v gcc g++ bison gawk m4 make patch makeinfo zstd" \
			>/dev/null || { vm_msg "FAIL: seed host lacks prerequisites (recreate it with create-build-vm.sh)"; rc=1; }
	fi
fi
start_measure
if ((rc == 0)) && selected check; then
	remote_run check "LFS=${LFS_DIR} bootstrap/check-host.sh" || rc=1
fi
if ((rc == 0)) && selected stage0; then
	remote_run stage0 "mkdir -p ${LFS_DIR} && LFS=${LFS_DIR} bootstrap/build-stage0.sh" || rc=1
fi
if ((rc == 0)) && selected stage3; then
	remote_run stage3 "LFS=${LFS_DIR} bootstrap/stage0-to-stage3.sh" || rc=1
fi
stop_measure

# --- gates ---------------------------------------------------------------------
peak=$(guest "awk -F, 'NR>1 && \$2>m {m=\$2} END {print m+0}' ${CSV} 2>/dev/null" || echo 0)
disk=$(vm_actual_size "${VM_WORK}/build.qcow2")
stage3=$(guest "ls -1 ~/yoicore/work/stage3/stage3-yoicore-*.tar.zst 2>/dev/null | tail -1" || true)
vm_msg "peak guest disk usage: $((peak / 1024)) MiB (gate 54 GB)"
vm_msg "build.qcow2 allocated: $((disk / 1048576)) MiB (gate 60 GB)"
((peak <= GATE_PEAK_KIB)) || { vm_msg "FAIL: peak above 54 GB"; rc=1; }
((disk <= GATE_DISK_BYTES)) || { vm_msg "FAIL: qcow2 above 60 GB"; rc=1; }
if selected stage3; then
	if [[ -n ${stage3} ]]; then
		vm_msg "stage3: ${stage3}"
	else
		vm_msg "FAIL: no stage3 tarball"
		rc=1
	fi
fi

if ((fetch)); then
	out=${VM_WORK}/bootstrap-out
	mkdir -p "${out}"
	guest "cd ~/e2e && tar -cf - *.log *.rc 2>/dev/null; true" | tar -C "${out}" -xf - || true
	guest "cat ${CSV}" >"${out}/measure.csv" 2>/dev/null || true
	if [[ -n ${stage3} ]]; then
		guest "cat ${stage3}" >"${out}/$(basename "${stage3}")"
		guest "cat ${stage3}.sha256" >"${out}/$(basename "${stage3}").sha256" || true
	fi
	vm_msg "logs and measurements in ${out}"
fi
vm_msg "$( ((rc == 0)) && echo PASS || echo FAIL ) after $((SECONDS - t0)) s"
exit "${rc}"
