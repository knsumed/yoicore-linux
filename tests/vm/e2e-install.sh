#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# E2E-2, automated installation (test plan §5, roadmap J4.3). For each
# combination of {ext4, btrfs} × {bios, uefi}:
#
#   1. create a 20 GB thin qcow2 and a throwaway SSH key;
#   2. boot the ISO with tests/vm/answers-e2e.toml (file system and SSH key
#      filled in) passed through QEMU fw_cfg; the live system runs
#      `yoi-installer --answers ... --yes`, prints YOICORE-INSTALL: OK|FAILED
#      on ttyS0 and powers off;
#   3. boot the installed disk: "login:" on ttyS0 within 180 s, then over SSH:
#      root file system type, firmware mode, hostname, `sudo -l -U tester`
#      lists (ALL : ALL) ALL, `passwd -S root` shows L (locked);
#      with btrfs also: an update, a system broken on purpose, the version from
#      before the update started from GRUB's menu, "yoi rollback" to keep it,
#      then the way back of the welcome program (its helper, without the window);
#      with ext4 its helper says that there are no versions;
#   4. delete the disk (mandatory cleanup) unless --keep.
#
# A signed ISO (YOI_ISO_KEY) has its signature checked; an unsigned one only
# its SHA256SUMS (C54).
#
# Usage: tests/vm/e2e-install.sh [--fs ext4|btrfs|all] [--firmware bios|uefi|all]
#                                [--desktop none|advina|NAME] [--keymap K]
#                                [--install-only] [--keep] ISO
#   --desktop advina  install @yoicore-desktop from the binhost (needs Internet),
#                     then check advina, greetd and its services on the disk
#   --desktop NAME    another desktop of the installer (gnome, kde...): check its login screen
#   --keymap K      console keymap of the answers (default us)
#   --encrypt PASSWORD  encrypt the disk, then type it at the start of the installed system
#   --windows       install in the free space of a disk that holds a stand-in for Windows
#                   (needs sfdisk, mkfs.vfat, mtools, grub-mkstandalone); UEFI only
#   --manual        the same disk, in partitions made before: the EFI partition is shared with
#                   "Windows" and an "Ubuntu", /home keeps its files, swap
#   --install-only  stop after step 2 (debugging the live side)
#   --keep          keep work/vm/install-<fs>-<fw>.qcow2
# Output: work/vm/install-<fs>-<fw>.{serial,boot}.log, work/vm/e2e-install.txt
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

fs_list=(ext4 btrfs) fw_list=(bios uefi) desktop=none keymap=us install_only=0 keep=0 encrypt="" windows=0 manual=0 iso=
while (($#)); do
	case $1 in
	--fs) [[ $2 == all ]] || fs_list=("$2"); shift 2 ;;
	--firmware) [[ $2 == all ]] || fw_list=("$2"); shift 2 ;;
	--desktop) desktop=$2; shift 2 ;;
	--keymap) keymap=$2; shift 2 ;;
	--encrypt) encrypt=$2; shift 2 ;;
	--windows) windows=1; fw_list=(uefi); shift ;;
	--manual) windows=1 manual=1; fw_list=(uefi); shift ;;
	--install-only) install_only=1; shift ;;
	--keep) keep=1; shift ;;
	-h | --help) sed -n '5,35p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
	*) iso=$1; shift ;;
	esac
done
[[ -f ${iso} ]] || vm_die "usage: $0 [options] ISO (see --help)"
for t in qemu-system-x86_64 qemu-img ssh ssh-keygen; do
	command -v "${t}" >/dev/null || vm_die "missing ${t}"
done

key=${VM_WORK}/e2e_ed25519
[[ -f ${key} ]] || ssh-keygen -q -t ed25519 -N "" -C yoicore-e2e -f "${key}"
pubkey=$(cat "${key}.pub")
password=yoicore-test # matches the hash in answers-e2e.toml
summary=${VM_WORK}/e2e-install.txt
: >"${summary}"

result() { # name verdict detail
	printf '%-18s %-5s %s\n' "$1" "$2" "$3" | tee -a "${summary}"
}

# A disk as Windows leaves it (partitions of start and size in MiB), in raw image $1.
# Its "Windows" is a GRUB that says so on the serial port and restarts.
windows_parts=("1 100" "101 16" "117 1024" "19968 500")
make_windows() { # raw
	local esp=$1.esp boot=$1.efi
	rm -f "$1" "${esp}"
	truncate -s 20G "$1"
	sfdisk --quiet "$1" <<-EOF
		label: gpt
		start=1MiB, size=100MiB, type=C12A7328-F81F-11D2-BA4B-00A0C93EC93B, name="EFI system partition", attrs="GUID:63"
		start=101MiB, size=16MiB, type=E3C9E316-0B5C-4DB8-817D-F92DF00215AE, name="Microsoft reserved partition"
		start=117MiB, size=1GiB, type=EBD0A0A2-B9E5-4433-87C0-68B6B72699C7, name="Basic data partition"
		start=19968MiB, size=500MiB, type=DE94BBA4-06D1-4D40-A16A-BFD50179D6AC, attrs="RequiredPartition GUID:63"
	EOF
	printf '%s\n' 'serial --unit=0 --speed=115200' 'terminal_output serial' \
		'echo WINDOWS-STAND-IN started' 'sleep 5' 'reboot' >"$1.cfg"
	grub-mkstandalone --format=x86_64-efi --output="${boot}" "boot/grub/grub.cfg=$1.cfg"
	truncate -s 100M "${esp}"
	mkfs.vfat -F 32 -s 1 "${esp}" >/dev/null
	mmd -i "${esp}" ::EFI ::EFI/Microsoft ::EFI/Microsoft/Boot ::EFI/Boot
	mcopy -i "${esp}" "${boot}" ::EFI/Microsoft/Boot/bootmgfw.efi
	mcopy -i "${esp}" "${boot}" ::EFI/Boot/bootx64.efi
	if ((manual)); then
		mmd -i "${esp}" ::EFI/ubuntu
		mcopy -i "${esp}" "${boot}" ::EFI/ubuntu/grubx64.efi
	fi
	dd if="${esp}" of="$1" bs=1M seek=1 conv=notrunc status=none
	dd if=/dev/urandom of="$1" bs=1M seek=101 count=1040 conv=notrunc status=none
	dd if=/dev/urandom of="$1" bs=1M seek=19968 count=500 conv=notrunc status=none
	rm -f "${esp}" "${boot}" "$1.cfg"
	((manual)) || return 0
	sfdisk --quiet --append "$1" <<-EOF
		start=1141MiB, size=1GiB
		start=2165MiB, size=1GiB
		start=3189MiB, size=256MiB
		start=3445MiB, size=16523MiB
	EOF
	# The files of a user "tester" from an earlier system, whose number is that of this process.
	mkdir -p "$1.home/tester"
	echo "from before" >"$1.home/tester/kept.txt"
	mkfs.ext4 -q -d "$1.home" "$1.ext4" 1G
	dd if="$1.ext4" of="$1" bs=1M seek=2165 conv=notrunc status=none
	rm -r "$1.home" "$1.ext4"
}
# What the installation must not change: their lines in the table and their bytes.
windows_state() { # raw
	local part
	sfdisk --dump "$1" | grep -E '^[^ ]+raw[1-4] :'
	for part in "${windows_parts[@]:manual}"; do # manual: yoiCore adds a file to the first
		dd if="$1" bs=1M skip="${part% *}" count="${part#* }" status=none | sha256sum
	done
}

# Run one combination; returns non-zero on the first failed check.
run_one() { # fs fw
	local fs=$1 fw=$2 name=install-$1-$2
	local disk=${VM_WORK}/${name}.qcow2 answers=${VM_WORK}/${name}.toml
	local log=${VM_WORK}/${name}.serial.log boot_log=${VM_WORK}/${name}.boot.log
	local pidf=${VM_WORK}/${name}.pid port fwargs start out out_menu qpid

	rm -f "${disk}" "${log}" "${boot_log}"
	local raw=${VM_WORK}/${name}.raw
	if ((windows)); then
		make_windows "${raw}" || return 1
		windows_state "${raw}" >"${VM_WORK}/${name}.windows-before.log"
		qemu-img convert -O qcow2 "${raw}" "${disk}" || return 1
		rm "${raw}"
	else
		qemu-img create -q -f qcow2 -o lazy_refcounts=on "${disk}" "${VM_DISK:-20G}"
	fi
	local mode=erase
	((windows)) && mode=free-space
	((manual)) && mode=manual
	sed -e "s|^filesystem = .*|filesystem = \"${fs}\"\nmode = \"${mode}\"|" \
	    -e "s|^ssh_authorized_keys = .*|ssh_authorized_keys = [\"${pubkey}\"]|" \
	    ${encrypt:+-e "/^filesystem = /a encryption_password = \"${encrypt}\""} \
	    -e "s|^keymap = .*|keymap = \"${keymap}\"|" \
	    -e "s|^name = \"none\"|name = \"${desktop}\"|" \
	    "${VM_TOP}/tests/vm/answers-e2e.toml" >"${answers}"
	((manual)) && sed -i '/^\[boot\]/i keep = ["/boot/efi", "/home"]\n[disk.partitions]\n"/boot/efi" = "/dev/vda1"\n"/boot" = "/dev/vda5"\n"/home" = "/dev/vda6"\nswap = "/dev/vda7"\n"/" = "/dev/vda8"\n' "${answers}"
	fwargs=$(vm_firmware_args "${fw}" "${name}")

	# --- step 2: unattended install from the ISO -------------------------------
	vm_msg "${name}: installing"
	start=${SECONDS}
	# shellcheck disable=SC2046,SC2086 # argument lists printed by the helpers
	qemu-system-x86_64 -name "yoicore-${name}" -machine q35 $(vm_accel_args) \
		-smp "${VM_CPUS}" -m 4G ${fwargs} $(vm_disk_args "${disk}") \
		-cdrom "${iso}" -boot d -nic user,model=virtio-net-pci \
		-fw_cfg name=opt/yoicore/answers,file="${answers}" \
		-display none -serial file:"${log}" -no-reboot \
		-daemonize -pidfile "${pidf}"
	qpid=$(cat "${pidf}") # QEMU deletes the pidfile when the guest powers off
	vm_wait_serial "${log}" "YOICORE-INSTALL: " "$(vm_timeout 3600)" "${qpid}" ||
		{ kill "${qpid}" 2>/dev/null; return 1; }
	if ! grep -qa "YOICORE-INSTALL: OK" "${log}"; then
		vm_msg "${name}: installer reported FAILED (see ${log})"
		kill "${qpid}" 2>/dev/null
		return 1
	fi
	vm_wait_exit "${qpid}" "$(vm_timeout 120)" || return 1
	vm_msg "${name}: installed in $((SECONDS - start)) s"
	((install_only)) && return 0

	# --- step 3: first boot of the installed system ----------------------------
	# UEFI: with the ISO still plugged in, the installer's boot entry must win.
	local medium=(-boot c)
	[[ ${fw} == bios ]] || medium=(-cdrom "${iso}")
	port=$(vm_free_port)
	local serial=${VM_WORK}/${name}.sock monitor=${VM_WORK}/${name}.monitor
	start=${SECONDS}
	# shellcheck disable=SC2046,SC2086
	qemu-system-x86_64 -name "yoicore-${name}-boot" -machine q35 $(vm_accel_args) \
		-smp "${VM_CPUS}" -m 4G ${fwargs} $(vm_disk_args "${disk}") "${medium[@]}" \
		-netdev user,id=n0,hostfwd=tcp:127.0.0.1:"${port}"-:22 -device virtio-net-pci,netdev=n0 \
		-display none -chardev socket,id=s0,path="${serial}",server=on,wait=off,logfile="${boot_log}" -serial chardev:s0 \
		-monitor unix:"${monitor}",server,nowait \
		-daemonize -pidfile "${pidf}"
	qpid=$(cat "${pidf}") # QEMU deletes the pidfile when the guest powers off
	booted() {
		if [[ ${encrypt} ]]; then
			vm_wait_serial "${boot_log}" "Enter passphrase" "$(vm_timeout 120)" "${qpid}" || return 1
			sleep 2
			printf '%s\r\n' "${encrypt}" | vm_monitor "${serial}"
		fi
		vm_wait_serial "${boot_log}" "login:" "$(vm_timeout 180)" "${qpid}"
	}
	booted || { kill "${qpid}" 2>/dev/null; return 1; }
	vm_msg "${name}: login prompt after $((SECONDS - start)) s"
	vm_wait_ssh "${port}" "${key}" tester "$(vm_timeout 60)" || { kill "${qpid}"; return 1; }

	guest() { vm_ssh "${port}" "${key}" tester "$@"; }
	check() { # label expected actual
		if [[ $3 == *"$2"* ]]; then
			vm_msg "  ok   $1"
		else
			vm_msg "  FAIL $1: expected '$2', got '$3'"
			return 1
		fi
	}
	welcome() { # arguments of the helper of this checkout: a system without a desktop has none
		guest "echo ${password} | sudo -S -p '' python3 yoi-welcome-helper $*"
	}
	restart() { # menu: choose the newest earlier version in GRUB
		: >"${boot_log}"
		guest "echo ${password} | sudo -S -p '' reboot" || true
		if [[ ${1:-} == menu ]]; then
			# The first key stops the countdown; the submenu is the last entry.
			for _ in {1..130}; do echo 'sendkey end'; done | vm_monitor "${monitor}"
			echo "screendump ${VM_WORK}/${name}.menu.ppm" | vm_monitor "${monitor}"
			printf 'sendkey %s\n' end ret | vm_monitor "${monitor}"
			sleep 3
			echo "screendump ${VM_WORK}/${name}.submenu.ppm" | vm_monitor "${monitor}"
			echo 'sendkey ret' | vm_monitor "${monitor}"
		fi
		booted && vm_wait_ssh "${port}" "${key}" tester "$(vm_timeout 60)"
	}
	as_root() { # script on stdin
		guest 'cat > root.sh' && guest "echo ${password} | sudo -S -p '' bash root.sh"
	}
	go_back() { # its last line is the verdict
		as_root <<-'SH' || { echo "the update failed"; return 1; }
			set -ex
			findmnt -rno TARGET,FSTYPE,OPTIONS | grep -E '^/(boot|home|var/log|var/lib/flatpak)? '
			yoi install --yes sys-process/htop
			cd /var/db/pkg/sys-process
			old=$(echo htop-[0-9]*)
			mv "$old" htop-0.1
			echo before > /etc/yoi-e2e
			yoi update --yes
			yoi rollback | grep 'before the update of'
			cat /boot/grub/custom.cfg
			# The worst update: no modules, no initramfs.
			echo after > /etc/yoi-e2e
			echo mine > /home/tester/kept
			chown tester /home/tester/kept
			rm -r /lib/modules/* /boot/initramfs-*
		SH
		restart menu || { echo "the earlier version does not start"; return 1; }
		guest findmnt -no OPTIONS / | grep 'subvol=/@snapshots/' || { echo "not the earlier version"; return 1; }
		as_root <<-'SH' || { echo "yoi rollback failed"; return 1; }
			set -ex
			grep before /etc/yoi-e2e
			python3 yoi-welcome-helper check | tee check.json
			grep -E '"running": [0-9]+, "waiting": false' check.json
			if yoi update --yes; then exit 1; fi
			yoi rollback --yes
		SH
		restart || { echo "no start after yoi rollback"; return 1; }
		# shellcheck disable=SC2016 # expanded in the guest
		guest 'set -ex; findmnt -no OPTIONS / | grep "subvol=/@$"; grep before /etc/yoi-e2e; grep mine kept; ls /lib/modules/$(uname -r)/modules.dep; ls -l /boot' ||
			{ echo "not the system from before"; return 1; }
		guest "echo ${password} | sudo -S -p '' yoi update --yes" || { echo "no update after yoi rollback"; return 1; }
		# Again as the welcome program does it.  Until the restart the system
		# that runs is a version too, but the way back is already chosen.
		as_root <<-'SH' || { echo "the welcome program does not go back"; return 1; }
			set -ex
			echo after > /etc/yoi-e2e
			python3 yoi-welcome-helper check | tee check.json
			grep '"running": null, "waiting": false, "error": ""' check.json
			newest=$(python3 -c 'import json; print(json.load(open("check.json"))["versions"][0]["id"])')
			python3 yoi-welcome-helper rollback "$newest"
			python3 yoi-welcome-helper check | tee check.json
			grep '"running": null, "waiting": true' check.json
			if yoi install --yes app-text/tree; then exit 1; fi
		SH
		restart || { echo "no start after the way back of the welcome program"; return 1; }
		guest 'set -ex; findmnt -no OPTIONS / | grep "subvol=/@$"; grep before /etc/yoi-e2e; grep mine kept' ||
			{ echo "the welcome program did not go back"; return 1; }
		welcome check | grep '"running": null, "waiting": false' || { echo "still going back after the restart"; return 1; }
		echo "came back"
	}
	old_kernels() { # two made from the real one: the older one goes; the last line is the verdict
		as_root <<-'SH' || { echo "the old kernel was not removed cleanly"; return 1; }
			set -ex
			yoi update --yes # yoi itself first
			v=$(uname -r) v=${v%-dist}
			cd /var/db/pkg/sys-kernel
			now=$(echo vanilla-kernel-"$v"*)
			for n in 6.1.1 6.1.2; do
				cp -al "/lib/modules/$v-dist" "/lib/modules/$n-dist"
				for f in vmlinuz-$v-dist initramfs-$v-dist.img; do cp "/boot/$f" "/boot/${f/$v/$n}"; done
				cp -a "$now" "vanilla-kernel-$n"
				mv "vanilla-kernel-$n/$now.ebuild" "vanilla-kernel-$n/vanilla-kernel-$n.ebuild"
				bunzip2 "vanilla-kernel-$n/environment.bz2"
				grep -rlIF "$v" "vanilla-kernel-$n" | xargs sed -i "s/${v//./\\.}/$n/g"
				bzip2 "vanilla-kernel-$n/environment"
			done
			grub-mkconfig -o /boot/grub/grub.cfg
			grep -c 6.1.1-dist /boot/grub/grub.cfg
			mv /var/db/pkg/sys-process/htop-[0-9]* /var/db/pkg/sys-process/htop-0.1 # something to update
			yoi update --yes | tee update.log
			grep 'vanilla-kernel-6.1.1' update.log
			ls -l /boot /lib/modules
			! ls -d /boot/*6.1.1-dist* /lib/modules/6.1.1-dist vanilla-kernel-6.1.1
			! grep 6.1.1-dist /boot/grub/grub.cfg
			ls "/boot/vmlinuz-$v-dist" "/boot/initramfs-$v-dist.img" /boot/vmlinuz-6.1.2-dist
			yoi remove --yes sys-kernel/vanilla-kernel:6.1.2 || yoi remove --yes =sys-kernel/vanilla-kernel-6.1.2
			! ls /boot/*6.1.2-dist*
			! grep 6.1.2-dist /boot/grub/grub.cfg
		SH
		restart || { echo "no start after old kernels went"; return 1; }
		echo "old one gone"
	}
	change_desktop() { # the button "Use it" of the window "yoi"; the last line is the verdict
		local to screen
		# The brackets: pgrep must not find the shell that runs it.  Without 3D, as here,
		# advina's compositor stops and agreety, a text login, takes its place.
		local -a all=('kde:[s]ddm-greeter' 'gnome:[g]nome-shell' 'xfce:[l]ightdm.*greeter' 'cosmic:[c]osmic-comp'
			'sway:[t]uigreet' 'advina:[a]dvina-compositor.*greeter|[a]greety')
		[[ -z ${OTHER_DESKTOPS:-} ]] || all=('cinnamon:[l]ightdm.*greeter' 'mate:[l]ightdm.*greeter'
			'lxqt:[s]ddm-greeter' 'budgie:[l]ightdm.*greeter' 'hyprland:[t]uigreet' 'niri:[t]uigreet')
		for to in "${all[@]}"; do
			screen=${to#*:} to=${to%%:*}
			as_root <<<"PKEXEC_UID=\$(id -u tester) /usr/libexec/yoi-welcome-helper desktop ${to}; e=\$?; df -h /; exit \$e" ||
				{ echo "${to} was not installed"; return 1; }
			restart || { echo "no start with ${to}"; return 1; }
			guest "for i in \$(seq 24); do ! pgrep -f '${screen}' || exit 0; sleep 5; done; exit 1" || { echo "no login screen of ${to}"; return 1; }
			sleep 20
			echo "screendump ${VM_WORK}/${name}.to-${to}.ppm" | vm_monitor "${monitor}"
			[[ ${to} == kde ]] || continue
			# The session itself: SDDM logs the user in.
			as_root <<<'mkdir -p /etc/sddm.conf.d; printf "[Autologin]\nUser=tester\nSession=plasma\n" >/etc/sddm.conf.d/e2e.conf'
			restart || { echo "no start into Plasma"; return 1; }
			# shellcheck disable=SC2016 # expanded in the guest
			guest 'for i in $(seq 24); do ! pgrep -x plasmashell || exit 0; sleep 5; done; exit 1' || { echo "Plasma does not start"; return 1; }
			sleep 60
			echo "screendump ${VM_WORK}/${name}.plasma.ppm" | vm_monitor "${monitor}"
		done
		echo "all start"
	}
	local efi=bios
	guest test -d /sys/firmware/efi && efi=uefi
	out=0
	check "root file system" "${fs}" "$(guest findmnt -no FSTYPE /)" || out=1
	check "firmware mode" "${fw}" "${efi}" || out=1
	check "hostname" "yoicore-e2e" "$(guest hostname)" || out=1
	# One that came with the image is older than the installation.
	check "a machine-id of its own" "new" "$(guest '[ /etc/machine-id -nt /etc/fstab ] && echo new')" || out=1
	check "sudo -l -U tester" "(ALL : ALL) ALL" \
		"$(guest "echo ${password} | sudo -S -p '' -l -U tester")" || out=1
	check "passwd -S root" "root L" \
		"$(guest "echo ${password} | sudo -S -p '' passwd -S root")" || out=1
	if [[ ${encrypt} ]]; then
		check "root is encrypted" "crypt" "$(guest "lsblk -sno TYPE \$(findmnt -nvo SOURCE /)")" || out=1
		check "disk space is given back" "/" "$(guest "echo ${password} | sudo -S -p '' fstrim --verbose /")" || out=1
		# A new kernel makes the start files again: they must still ask for the password.
		guest "echo ${password} | sudo -S -p '' yoi install --yes --reinstall sys-kernel/vanilla-kernel" >"${VM_WORK}/${name}.kernel.log" 2>&1 || out=1
		: >"${boot_log}"
		guest "echo ${password} | sudo -S -p '' reboot" || true
		booted || { kill "${qpid}" 2>/dev/null; return 1; }
		vm_wait_ssh "${port}" "${key}" tester "$(vm_timeout 60)" || { kill "${qpid}"; return 1; }
		check "starts after a kernel update" "crypt" "$(guest "lsblk -sno TYPE \$(findmnt -nvo SOURCE /)")" || out=1
	fi
	if ((windows)); then
		out_menu=$(guest "echo ${password} | sudo -S -p '' grep -E '^(menuentry|submenu)' /boot/grub/grub.cfg")
		check "yoiCore in the boot menu" "menuentry 'yoiCore" "${out_menu}" || out=1
		check "Windows in the boot menu" "menuentry 'Windows'" "${out_menu}" || out=1
		check "no lines of the firmware in the boot menu" "0" "$(grep -c BootNext <<<"${out_menu}")" || out=1
		if ((manual)); then
			check "Ubuntu in the boot menu" "menuentry 'Ubuntu'" "${out_menu}" || out=1
			check "the files of /home are kept" "from before" "$(guest 'cat kept.txt')" || out=1
			check "and belong to the user" "tester" "$(guest 'stat -c %U kept.txt; touch kept.txt || echo refused')" || out=1
			check "/home is the partition" "/dev/vda6" "$(guest 'findmnt -nvo SOURCE /home')" || out=1
			check "the swap partition is used" "/dev/vda7" "$(guest 'cat /proc/swaps')" || out=1
		fi
		# Windows (or Ubuntu) is the last entry; the stand-in restarts the computer, into yoiCore.
		restart menu || { kill "${qpid}" 2>/dev/null; return 1; }
		cp "${VM_WORK}/${name}.menu.ppm" "${VM_WORK}/${name}.windows-menu.ppm"
		check "Windows starts from the boot menu" "WINDOWS-STAND-IN started" \
			"$(grep -ao 'WINDOWS-STAND-IN started' "${boot_log}" | head -n 1)" || out=1
	fi
	guest 'cat > yoi-welcome-helper' <"${VM_TOP}/welcome/yoi-welcome-helper"
	if [[ ${fs} == btrfs ]]; then
		go_back >"${VM_WORK}/${name}.rollback.log" 2>&1 || true
		check "goes back to before an update" "came back" "$(tail -1 "${VM_WORK}/${name}.rollback.log")" || out=1
		old_kernels >"${VM_WORK}/${name}.kernels.log" 2>&1 || true
		check "an update removes the oldest kernel" "old one gone" "$(tail -1 "${VM_WORK}/${name}.kernels.log")" || out=1
	else
		check "no earlier versions on ${fs}" '"versions": [], "running": null, "waiting": false, "error": ""' "$(welcome check)" || out=1
	fi
	if [[ ${desktop} == advina ]]; then
		check "advina compositor" "yes" "$(guest 'test -x /usr/bin/advina-compositor && echo yes')" || out=1
		# shellcheck disable=SC2016 # expanded in the guest
		check "services in default" "dbus seatd greetd" \
			"$(guest 'for s in dbus seatd greetd; do [ -e /etc/runlevels/default/$s ] && printf "%s " $s; done')" || out=1
		check "greetd running" "started" "$(guest 'rc-service greetd status' 2>&1)" || out=1
		change_desktop >"${VM_WORK}/${name}.plasma.log" 2>&1 || true
		check "other desktops added later" "all start" "$(tail -1 "${VM_WORK}/${name}.plasma.log")" || out=1
	elif [[ ${desktop} != none ]]; then
		# shellcheck disable=SC2016 # expanded in the guest
		check "a login screen runs" "yes" \
			"$(guest 'for p in greetd gdm sddm lightdm; do ! pgrep -x $p >/dev/null || echo yes; done')" || out=1
		check "NetworkManager running" "started" "$(guest 'rc-service NetworkManager status' 2>&1)" || out=1
	fi
	guest "echo ${password} | sudo -S -p '' poweroff" || true
	vm_wait_exit "${qpid}" "$(vm_timeout 120)" || out=1
	if ((windows)); then
		qemu-img convert -O raw "${disk}" "${raw}"
		windows_state "${raw}" >"${VM_WORK}/${name}.windows-after.log"
		rm "${raw}"
		check "the partitions of Windows are unchanged" "same" \
			"$(cmp "${VM_WORK}/${name}".windows-{before,after}.log 2>&1 && echo same)" || out=1
	fi
	return "${out}"
}

rc=0
for fs in "${fs_list[@]}"; do
	for fw in "${fw_list[@]}"; do
		name=install-${fs}-${fw}
		if [[ ${fw} == uefi ]] && ! vm_find_ovmf >/dev/null; then
			result "${name}" SKIP "OVMF not installed"
			continue
		fi
		if run_one "${fs}" "${fw}"; then
			result "${name}" PASS "disk $(($(vm_actual_size "${VM_WORK}/${name}.qcow2") / 1048576)) MiB"
		else
			result "${name}" FAIL "logs: ${VM_WORK}/${name}.*.log"
			rc=1
		fi
		rm -f "${VM_WORK}/${name}.pid"
		((keep)) || rm -f "${VM_WORK}/${name}.qcow2" "${VM_WORK}/${name}.vars.fd"
	done
done
vm_msg "summary in ${summary}"
exit "${rc}"
