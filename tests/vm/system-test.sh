#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# E2E-5, use an installed system: install the ISO with the French keyboard
# (tests/vm/e2e-install.sh), boot the disk, then run these cases, each with
# its own verdict (one that fails does not stop the others):
#   keyboard    log in on tty1 with keys pressed as on a French keyboard; the
#               layout is also set for X11 and Wayland;
#   packages    yoi install, run and yoi remove three small packages; the
#               message for an unknown name;
#   source      yoi install --source compiles, installs and runs a program;
#   flatpak     a program from Flathub, which is there from the start, is
#               installed and runs in its sandbox as a plain user;
#   signatures  tests/vm/signature-check.sh; SKIP on an unsigned system;
#   update      yoi update: the recipes are those of the branch "recipes",
#               the kernel and the firmware are installed once more and
#               make one new initramfs (C86), the system boots again.
#
# Usage: tests/vm/system-test.sh ISO      (needs Internet)
# Output: work/vm/system/{results.txt,*.log,tty1.ppm}; exit 0 without a FAIL.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

iso=${1:?usage: $0 ISO}
out=${VM_WORK}/system disk=${VM_WORK}/install-btrfs-bios.qcow2 key=${VM_WORK}/e2e_ed25519
monitor=${VM_WORK}/monitor recipes=https://github.com/${GITHUB_REPOSITORY:-knsumed/yoicore-linux}.git
rm -rf "${out}"
mkdir -p "${out}"
rc=0 qpid=''

result() { # case PASS|FAIL|SKIP detail
	printf '%-12s %-4s %s\n' "$1" "$2" "$3" | tee -a "${out}/results.txt"
	[[ $2 != FAIL ]] || rc=1
}
guest() { vm_ssh "${port}" "${key}" tester "$@"; }
boot() { # log-name
	port=$(vm_free_port)
	# shellcheck disable=SC2046 # argument lists printed by the helpers
	qemu-system-x86_64 -name yoicore-system -machine q35 $(vm_accel_args) \
		-smp "${VM_CPUS}" -m 4G $(vm_disk_args "${disk}") -boot c \
		-netdev user,id=n0,hostfwd=tcp:127.0.0.1:"${port}"-:22 -device virtio-net-pci,netdev=n0 \
		-display none -serial file:"${out}/$1.log" \
		-monitor unix:"${monitor}",server,nowait -daemonize -pidfile "${VM_WORK}/system.pid"
	qpid=$(cat "${VM_WORK}/system.pid")
	VM_SSH_CONTROL=$(mktemp -u) # one login for all commands, as in desktop-test.sh
	vm_wait_serial "${out}/$1.log" "login:" "$(vm_timeout 180)" "${qpid}" &&
		vm_wait_ssh "${port}" "${key}" tester "$(vm_timeout 60)"
}

"${VM_TOP}/tests/vm/e2e-install.sh" --fs btrfs --firmware bios --keymap fr \
	--install-only --keep "${iso}" || { result install FAIL "the installation failed"; exit 1; }
trap 'kill "${qpid}" 2>/dev/null || true; rm -f "${disk}"' EXIT
boot boot || { result boot FAIL "the installed system does not boot (boot.log)"; exit 1; }
guest "echo yoicore-test | sudo -S -p '' sh -c 'echo \"tester ALL=(ALL) NOPASSWD: ALL\" > /etc/sudoers.d/99-e2e'"

# The cases: "why" is the detail of the verdict.
# shellcheck disable=SC2317 # called by run_case
keyboard() {
	local f
	for f in /etc/X11/xorg.conf.d/00-keyboard.conf /etc/env.d/02keyboard; do
		guest "grep '\"fr\"' ${f}" || { why="no \"fr\" in ${f}"; return 1; }
	done
	printf 'sendkey %s\n' t e s t e r ret | vm_monitor "${monitor}"
	sleep 5
	# yoicore-test, the password of answers-e2e.toml: "-" is the key 6.
	printf 'sendkey %s\n' y o i c o r e 6 t e s t ret | vm_monitor "${monitor}"
	sleep 10
	# touch azqwm-1: the letters and the digits that move too.
	printf 'sendkey %s\n' t o u c h spc q w a z semicolon 6 shift-1 ret | vm_monitor "${monitor}"
	sleep 5
	echo "screendump ${out}/tty1.ppm" | vm_monitor "${monitor}"
	guest "test -e azqwm-1" || { why="the login or the typing on tty1 failed (tty1.ppm)"; return 1; }
	why="tty1 login and typing with French keys; X11 and Wayland set to fr"
}

# shellcheck disable=SC2317 # called by run_case
clock() {
	guest "sudo date -s 2020-01-01 && sudo rc-service chronyd restart" || { why="chronyd does not start"; return 1; }
	guest "for i in \$(seq 60); do [ \$(date +%Y) != 2020 ] && exit; sleep 2; done; chronyc -n sources; exit 1" ||
		{ why="the clock stays wrong"; return 1; }
	why="set to 2020, right again: $(guest date -u +%F)"
}

# shellcheck disable=SC2317 # called by run_case
packages() {
	local atoms="app-text/tree sys-process/htop app-misc/figlet" p message status=0
	for p in tree htop figlet; do
		! guest "command -v ${p}" || { why="${p} is there before its installation"; return 1; }
	done
	guest "sudo yoi install --yes ${atoms}" || { why="yoi install fails"; return 1; }
	guest "tree -L 1 /etc/portage && htop --version && figlet yoi" || { why="a program does not run"; return 1; }
	guest "sudo yoi remove --yes ${atoms}" || { why="yoi remove fails"; return 1; }
	for p in tree htop figlet; do
		! guest "command -v ${p}" || { why="${p} is still there after its removal"; return 1; }
	done
	message=$(guest "sudo yoi install --yes no-such-program 2>&1") || status=$?
	echo "${message}"
	[[ ${status} == 1 && ${message} == *"no-such-program: not in the repository"* ]] ||
		{ why="unknown name: exit ${status} or another message"; return 1; }
	why="${atoms} installed, run, removed; unknown name: exit 1 and its message"
}

# shellcheck disable=SC2317 # called by run_case
source_build() {
	guest "sudo yoi install --yes --source app-misc/figlet && figlet yoi" || { why="--source fails"; return 1; }
	guest "sudo yoi remove --yes app-misc/figlet" || { why="yoi remove fails"; return 1; } # signatures installs it
	why="app-misc/figlet compiled, installed, run"
}

# shellcheck disable=SC2317 # called by run_case
flatpak() {
	local app=org.gnome.Mahjongg seen
	guest "sudo yoi install --yes sys-apps/flatpak" || { why="yoi install fails"; return 1; }
	guest "flatpak remotes | grep flathub" || { why="Flathub is not set up"; return 1; }
	guest "sudo rc-service dbus start; sudo flatpak install -y --noninteractive flathub ${app}" ||
		{ why="flatpak install fails"; return 1; }
	seen=$(guest "dbus-run-session flatpak run --command=sh ${app} -c 'id -u; ls /etc/portage; gnome-mahjongg --version'" 2>&1) || true
	echo "${seen}"
	[[ ${seen} == *"gnome-mahjongg "[0-9]* ]] || { why="${app} does not run"; return 1; }
	[[ ${seen} == *"/etc/portage"*"No such file"* ]] || { why="no sandbox: ${app} sees the system"; return 1; }
	why="${app} from Flathub installed; runs in its sandbox"
}

# shellcheck disable=SC2317 # called by run_case
update() {
	local head branch merged made
	# The branch can be published again during the update: its commit before or after.
	branch=$(git ls-remote "${recipes}" refs/heads/recipes | cut -f 1)
	guest "sudo yoi update --yes" | tee "${out}/update.txt" || { why="yoi update fails"; return 1; }
	head=$(guest "sudo git -c safe.directory='*' -C /var/db/repos/yoicore rev-parse HEAD")
	branch+=" $(git ls-remote "${recipes}" refs/heads/recipes | cut -f 1)"
	echo "recipes: ${head}; branch: ${branch}"
	[[ -n ${head} && " ${branch} " == *" ${head} "* ]] || { why="the recipes are not those of the branch"; return 1; }
	merged=$(grep -c '^([0-9/]*) installing ' "${out}/update.txt") || true
	guest "touch before; sudo yoi install --yes --reinstall sys-kernel/vanilla-kernel sys-kernel/linux-firmware" |
		tee "${out}/kernel.txt" || { why="the kernel cannot be installed again"; return 1; }
	made=$(grep -c 'Creating image file' "${out}/kernel.txt") || true
	[[ ${made} == 1 && -n $(guest "sudo find /boot -maxdepth 1 -newer before -name '*init*'") ]] ||
		{ why="${made} initramfs made for the kernel and the firmware, or not in /boot"; return 1; }
	guest "sudo poweroff" || true
	vm_wait_exit "${qpid}" "$(vm_timeout 120)" || { why="no power-off after the update"; return 1; }
	boot reboot || { why="the updated system does not boot (reboot.log)"; return 1; }
	why="recipes ${head:0:12}, ${merged} packages; one initramfs; boots again, Linux $(guest uname -r)"
}

run_case() { # function (not in a subshell: update starts another QEMU)
	why=''
	vm_msg "$1"
	if "$1" >"${out}/$1.log" 2>&1; then
		result "$1" PASS "${why}"
	else
		tail -n 15 "${out}/$1.log"
		result "$1" FAIL "${why}"
	fi
}
run_case clock
run_case keyboard
run_case packages
run_case source_build
run_case flatpak
if guest "test -e /etc/portage/make.conf/50-unsigned.conf"; then
	result signatures SKIP "the installed system is not signed: nothing was checked"
elif guest "sudo bash -s" <"${VM_TOP}/tests/vm/signature-check.sh" >"${out}/signatures.log" 2>&1; then
	result signatures PASS "$(grep -c '^ok ' "${out}/signatures.log") checks (signatures.log)"
else
	tail -n 30 "${out}/signatures.log"
	result signatures FAIL "$(grep '^FAIL' "${out}/signatures.log" || echo "see signatures.log")"
fi
run_case update # last: the only case that changes the system for good
exit "${rc}"
