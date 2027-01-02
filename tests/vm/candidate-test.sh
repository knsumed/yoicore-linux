#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Try updates before anybody gets them (architecture C157): install KDE Plasma from the
# ISO, and the published versions of the packages to try; serve the new ones to
# it and run "yoi update", as a user would.  Then:
#   every package has its new version, and its programs and Python modules that
#   started before still start (tools/smoke_test.py);
#   the system starts again, with the new kernel if there is one;
#   the login, sound, Wi-Fi, Bluetooth, sleep... of desktop-test.sh pass.
#
# Usage: tests/vm/candidate-test.sh DIRECTORY ISO   (a PKGDIR with its Packages; needs Internet)
# Output: work/vm/candidate/broken.tsv: "package<TAB>why", "*" for all of them;
# *.log.  Exit 0 when the verdicts are in, broken packages or not.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

candidate=$(realpath "${1:?usage: $0 DIRECTORY ISO}") iso=${2:?usage: $0 DIRECTORY ISO}
out=${VM_WORK}/candidate disk=${VM_WORK}/install-btrfs-bios.qcow2 key=${VM_WORK}/e2e_ed25519
rm -rf "${out}"
mkdir -p "${out}"
: >"${out}/broken.tsv"
qpid='' web=''
VM_SSH_TIMEOUT=7200 # an update that waits for ever is a verdict, a job that GitHub stops is none
guest() { vm_ssh "${port}" "${key}" tester "$@"; }
all() { # why: blames every package
	printf '*\t%s\n' "$1" | tee -a "${out}/broken.tsv"
	exit 0
}
boot() { # log-name
	port=$(vm_free_port)
	# shellcheck disable=SC2046 # argument lists printed by the helpers
	qemu-system-x86_64 -name yoicore-candidate -machine q35 $(vm_accel_args) \
		-smp "${VM_CPUS}" -m "${VM_RAM}" $(vm_disk_args "${disk}") -boot c \
		-netdev user,id=n0,hostfwd=tcp:127.0.0.1:"${port}"-:22 -device virtio-net-pci,netdev=n0 \
		-display none -serial file:"${out}/$1.log" -daemonize -pidfile "${VM_WORK}/candidate.pid"
	qpid=$(cat "${VM_WORK}/candidate.pid")
	VM_SSH_CONTROL=$(mktemp -u)
	vm_wait_serial "${out}/$1.log" "login:" "$(vm_timeout 180)" "${qpid}" &&
		vm_wait_ssh "${port}" "${key}" tester "$(vm_timeout 90)"
}

# Lines "package-version package:slot".
awk -v RS= -F'\n' '{
	cpv = ""; slot = "0"
	for (i = 1; i <= NF; i++) { if ($i ~ /^CPV: /) cpv = substr($i, 6); if ($i ~ /^SLOT: /) slot = substr($i, 7) }
	sub("/.*", "", slot); cp = cpv; sub(/-[0-9][A-Za-z0-9_.]*(-r[0-9]+)?$/, "", cp)
	if (cpv) print cpv, cp ":" slot }' "${candidate}/Packages" | sort >"${out}/new.txt"
[[ -s ${out}/new.txt ]] || { vm_msg "nothing to try"; exit 0; }
cut -d' ' -f2 "${out}/new.txt" >"${out}/packages.txt"

# What fails before the updates are there is no fault of theirs: no verdict.
VM_DISK=60G "${VM_TOP}/tests/vm/e2e-install.sh" --fs btrfs --firmware bios --desktop kde \
	--install-only --keep "${iso}" || vm_die "the ISO does not install"
trap 'kill ${qpid} ${web} 2>/dev/null || true' EXIT
boot before || vm_die "the installed system does not start"
guest "echo yoicore-test | sudo -S -p '' sh -c 'echo \"tester ALL=(ALL) NOPASSWD: ALL\" > /etc/sudoers.d/test'"
guest "sudo yoi update --yes" >"${out}/update-before.log" 2>&1 || vm_die "no update from the binhost (update-before.log)"
guest "cat > packages.txt" <"${out}/packages.txt"
guest "cat > smoke_test.py" <"${VM_TOP}/tools/smoke_test.py"
# The versions of now: together, or what exclude each other one by one, for an hour at most.
guest "bash -s" >"${out}/install-before.log" 2>&1 <<'SH' || true
mapfile -t p <packages.txt
sudo yoi install --yes "${p[@]}" </dev/null && exit
for x in "${p[@]}"; do
	((SECONDS < 3600)) || break
	# Without the slot where that is the version: this one moves on with an update.
	sudo timeout 900 yoi install --yes "$x" </dev/null || sudo timeout 900 yoi install --yes "${x%:*}" </dev/null || echo "not tried: $x"
done
SH
smoke() { # name
	guest "cut -d: -f1 packages.txt | sort -u | xargs sudo timeout 3600 python3 smoke_test.py" >"${out}/smoke-$1.log" 2>&1 || true
	# package and test, without the message
	sed -nE 's/^(\S+) FAIL ([^:]+):.*/\1 \2/p' "${out}/smoke-$1.log" | sort -u >"${out}/smoke-$1.txt"
}
smoke before
installed() { # as new.txt
	# shellcheck disable=SC2016 # expanded in the guest
	guest 'cd /var/db/pkg; for d in */*; do read -r s <"$d/SLOT"; echo "$d ${s%%/*}"; done' |
		sed -E 's/^(\S+)(-[0-9][A-Za-z0-9_.]*(-r[0-9]+)?) (\S+)$/\1\2 \1:\4/'
}
installed >"${out}/before.txt"

web_port=$(vm_free_port)
python3 -m http.server --bind 127.0.0.1 --directory "${candidate}" "${web_port}" >"${out}/web.log" 2>&1 &
web=$!
printf '[candidate]\nsync-uri = http://10.0.2.2:%s\npriority = 99\nverify-signature = false\n' "${web_port}" |
	guest "sudo tee /etc/yoi/binrepos.conf/candidate.conf"
guest "sudo yoi refresh" >"${out}/refresh.log" 2>&1 || vm_die "no package lists (refresh.log)"
guest "sudo yoi update --yes" >"${out}/update.log" 2>&1 || all "yoi update fails: $(grep -a '^error' "${out}/update.log" | tail -1)"
installed >"${out}/after.txt" || all "the system does not answer after the update"
while read -r cpv p; do
	if ! grep -q " ${p//./\\.}$" "${out}/before.txt"; then
		vm_msg "not tried: ${cpv}"
	elif ! grep -qxF "${cpv} ${p}" "${out}/after.txt"; then
		printf '%s\tyoi update does not take %s\n' "${p%:*}" "${cpv}" >>"${out}/broken.tsv"
	fi
done <"${out}/new.txt"
smoke after
grep -q ' packages failed$' "${out}/smoke-after.log" || all "the programs cannot be tried after the update"
comm -13 "${out}/smoke-before.txt" "${out}/smoke-after.txt" |
	while read -r p what; do printf '%s\t%s does not start\n' "${p}" "${what}"; done | tee -a "${out}/broken.tsv"

guest "sudo yoi remove --yes --force app-misc/tmux" >/dev/null 2>&1 || true # desktop-test.sh installs it itself
guest "sudo poweroff" || true
vm_wait_exit "${qpid}" "$(vm_timeout 180)" || all "no power-off after the update"
boot after || all "the system does not start after the update"
kernel=$(sed -n 's|^sys-kernel/vanilla-kernel-\(\S*\) .*|\1|p' "${out}/new.txt")
running=$(guest uname -r) || all "the system does not answer after the restart"
[[ -z ${kernel} || ${running} == "${kernel%-r*}-dist" ]] || all "the kernel ${kernel} does not start, but ${running}"
guest "sudo poweroff" || true
vm_wait_exit "${qpid}" "$(vm_timeout 180)" || all "no power-off after the restart"
mv "${disk}" "${disk}.updated"
# Twice: one test of the desktop that fails once is no proof.
for attempt in 1 2; do
	qemu-img create -q -f qcow2 -b "${disk}.updated" -F qcow2 "${disk}"
	! "${VM_TOP}/tests/vm/desktop-test.sh" --login --installed kde "${iso}" || { vm_msg "the desktop passes"; exit 0; }
	cp -r "${VM_WORK}/desktop-kde" "${out}/desktop-kde-${attempt}"
done
all "KDE Plasma: $(cut -c1-200 "${VM_WORK}/desktop-kde/verdict.txt")"
