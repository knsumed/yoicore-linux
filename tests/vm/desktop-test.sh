#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# E2E-4, start a desktop for real: install the ISO (tests/vm/e2e-install.sh),
# boot the disk, install the desktop from the public binhost, log the test
# user in with greetd through the session file a login screen would use, and
# take screenshots.  PASS: the compositor (or X session) still runs after
# SETTLE seconds, the same process, and neither screenshot is empty; the
# second one has a terminal window opened in the session.
#
# Usage: tests/vm/desktop-test.sh DESKTOP ISO
# DESKTOP: a name of the table below.  The installer's own way to install
# advina is the business of e2e-install.sh --desktop advina.
# Output: work/vm/desktop-<name>/{verdict.txt,*.png,*.log}
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

SETTLE=${SETTLE:-40}
desktop=${1:?usage: $0 DESKTOP ISO} iso=${2:?usage: $0 DESKTOP ISO}
x11='' bare=''
# bare: nothing on the screen until a program opens.
# process: its name as in /proc/PID/comm (15 characters)
case ${desktop} in
	advina) atoms="@yoicore-desktop" process=advina-composit session=advina ;;
	hyprland) atoms="@yoicore-wayland-tiling" process=Hyprland session=hyprland ;;
	niri) atoms="gui-wm/niri gui-apps/xwayland-satellite gui-apps/fuzzel gui-apps/waybar gui-terms/alacritty" process=niri session=niri ;;
	sway) atoms="gui-wm/sway gui-apps/swaybg gui-apps/wmenu" process=sway session=sway ;;
	labwc) bare=1 atoms="gui-wm/labwc" process=labwc session=labwc ;;
	cosmic) atoms="cosmic-base/cosmic-meta" process=cosmic-comp session=cosmic ;;
	kde) atoms="kde-plasma/plasma-desktop kde-plasma/plasma-workspace kde-plasma/kwin" process=kwin_wayland session=plasma ;;
	gnome) atoms="gnome-base/gnome-shell gnome-base/gnome-session" process=gnome-shell session=gnome ;;
	xfce) x11=1 atoms="xfce-base/xfce4-meta" process=xfce4-session session=xfce ;;
	mate) x11=1 atoms="mate-base/mate" process=mate-session session=mate ;;
	cinnamon) x11=1 atoms="gnome-extra/cinnamon" process=cinnamon session=cinnamon ;;
	lxqt) x11=1 atoms="lxqt-base/lxqt-meta x11-wm/openbox" process=lxqt-session session=lxqt ;;
	lxqt-wayland) atoms="lxqt-base/lxqt-meta" process=lxqt-session session=lxqt-wayland ;;
	i3) x11=1 atoms="x11-wm/i3 x11-misc/i3status" process=i3 session=i3 ;;
	openbox) x11=1 bare=1 atoms="x11-wm/openbox" process=openbox session=openbox ;;
	*) vm_die "unknown desktop ${desktop}" ;;
esac
# What the login screen, the terminal of the second screenshot and X need.
atoms+=" gui-libs/greetd-openrc media-fonts/dejavu app-misc/fastfetch"
if [[ ${x11} ]]; then
	atoms+=" x11-base/xorg-server x11-apps/xinit x11-drivers/xf86-input-libinput x11-terms/xterm"
else
	atoms+=" gui-terms/foot"
fi

out=${VM_WORK}/desktop-${desktop}
rm -rf "${out}"
mkdir -p "${out}"
verdict() { # PASS|FAIL reason
	echo "$1 ${desktop}: $2" | tee "${out}/verdict.txt"
	[[ $1 == PASS ]]
}

"${VM_TOP}/tests/vm/e2e-install.sh" --fs ext4 --firmware bios --desktop none \
	--install-only --keep "${iso}" || verdict FAIL "the installation failed"

disk=${VM_WORK}/install-ext4-bios.qcow2 key=${VM_WORK}/e2e_ed25519
port=$(vm_free_port)
# 3D for the guest (virgl) on the host's software renderer: niri and advina
# refuse a graphics card without it.
export DISPLAY=:77
Xvfb "${DISPLAY}" -screen 0 1920x1200x24 >"${out}/xvfb.log" 2>&1 &
xpid=$!
sleep 2
# shellcheck disable=SC2046 # argument lists printed by the helpers
qemu-system-x86_64 -name "yoicore-${desktop}" -machine q35 $(vm_accel_args) \
	-smp "${VM_CPUS}" -m "${VM_RAM}" $(vm_disk_args "${disk}") -boot c \
	-netdev user,id=n0,hostfwd=tcp:127.0.0.1:"${port}"-:22 -device virtio-net-pci,netdev=n0 \
	-vga none -device virtio-vga-gl,xres=1280,yres=800 -device virtio-tablet-pci -display sdl,gl=on \
	-serial file:"${out}/boot.log" \
	-monitor unix:"${VM_WORK}/monitor",server,nowait -daemonize -pidfile "${VM_WORK}/desktop.pid"
qpid=$(cat "${VM_WORK}/desktop.pid")
trap 'kill "${qpid}" "${xpid}" 2>/dev/null || true' EXIT

# One login for all commands: pam_openrc 0.64 loses count of logins that follow
# each other within a second, then stops the user's services (GNOME) at a logout.
VM_SSH_CONTROL=$(mktemp -u)
guest() { vm_ssh "${port}" "${key}" tester "$@"; }
root() { guest sudo bash -s "$@"; } # script on stdin
greetd_config() { # as the installer writes it; agreety replaces advina's when absent
	PYTHONPATH=${VM_TOP}/installer python3 -c 'from yoi_installer.steps import GREETD_CONFIG; print(GREETD_CONFIG)'
}
screenshot() { # name
	# SDL centres its first, 640x480 window, which then grows.
	import -window root -crop 1280x800+640+360 +repage "${out}/$1.png"
	local colours
	colours=$(identify -format %k "${out}/$1.png")
	vm_msg "$1.png: ${colours} colours"
	# A black screen with a cursor or a text console has fewer.
	((colours >= ${MIN_COLOURS:-64}))
}

vm_wait_serial "${out}/boot.log" "login:" "$(vm_timeout 180)" "${qpid}" || verdict FAIL "no login prompt"
vm_wait_ssh "${port}" "${key}" tester "$(vm_timeout 60)" || verdict FAIL "no SSH"
guest "echo yoicore-test | sudo -S -p '' sh -c 'echo \"tester ALL=(ALL) NOPASSWD: ALL\" > /etc/sudoers.d/test'"

# The recipes and the binhost list of this checkout: the ISO can be older.
tar -C "${VM_TOP}/repo" -cz yoicore | guest "sudo rm -rf /var/db/repos/yoicore && sudo tar -xzC /var/db/repos --no-same-owner"
sed 's/^verify-signature = true/verify-signature = false/' \
	"${VM_TOP}/config/client/etc/portage/binrepos.conf/yoicore.conf" |
	guest "sudo tee /etc/portage/binrepos.conf/yoicore.conf >/dev/null"
vm_msg "installing ${atoms}"
# shellcheck disable=SC2086 # a list
root ${atoms} >"${out}/emerge.log" 2>&1 <<'SH' || verdict FAIL "the packages do not install (emerge.log)"
touch /root/before
# iso-20261223: D-Bus cannot start services (elogind), its helper has LFS's group.
if [ "$(stat -c %G /usr/libexec/dbus-daemon-launch-helper)" != messagebus ]; then
	emerge --getbinpkgonly --oneshot --color=n sys-apps/dbus
fi
emerge --getbinpkgonly --binpkg-respect-use=n --noreplace --update --verbose --color=n "$@"
SH
root >"${out}/missing-libraries.log" 2>&1 <<'SH' || true
find /usr/bin /usr/lib /usr/libexec -cnewer /root/before -type f \( -perm -u+x -o -name '*.so*' \) |
	while read -r f; do
		ldd "$f" 2>/dev/null | grep 'not found' | sed "s|^|$f: |"
	done | sort -u
SH
[[ ! -s ${out}/missing-libraries.log ]] || { vm_msg "missing libraries:"; head -20 "${out}/missing-libraries.log"; }

root "${session}" "${x11}" >"${out}/setup.log" 2>&1 <<'SH' || verdict FAIL "no session file ${session}.desktop (setup.log)"
set -ex
ls /usr/share/wayland-sessions /usr/share/xsessions || true
dir=wayland-sessions type=wayland start=
if [ -n "$2" ]; then dir=xsessions type=x11 start=startx; fi
# GNOME expects the session bus from its login screen, GDM.
[ "$1" != gnome ] || start=dbus-run-session
[ "$1" != gnome ] || patch -d /etc/user/init.d -p3 < /var/db/repos/yoicore/gnome-base/gnome-session-openrc/files/gnome-session-openrc-50.0-openrc-services.patch # TEMPORARY
f=/usr/share/$dir/$1.desktop
cat "$f"
exec_=$(sed -n 's/^Exec=//p' "$f" | head -1)
[ -z "$2" ] || exec_=$(command -v ${exec_%% *})
names=$(sed -n 's/^DesktopNames=//p' "$f" | tr ';' ':' | sed 's/:$//')
mkdir -p /usr/local/bin
cat > /usr/local/bin/test-session <<EOS
#!/bin/sh
export XDG_SESSION_TYPE=$type XDG_CURRENT_DESKTOP=${names:-$1} XDG_SESSION_DESKTOP=$1
env
exec $start $exec_
EOS
sed -i '1a exec >/var/tmp/session.log 2>\&1' /usr/local/bin/test-session
chmod 755 /usr/local/bin/test-session
for u in tester greetd; do
	for g in seat video input; do ! getent group $g || usermod --append --groups $g $u; done
done
for s in dbus seatd; do
	[ ! -e /etc/init.d/$s ] || { rc-update add $s default; rc-service $s start; }
done
SH
greetd_config | guest "sudo tee /etc/greetd/config.toml" >/dev/null
if [[ ${desktop} == advina ]]; then
	guest "sudo rc-service greetd restart" >>"${out}/setup.log" 2>&1
	sleep "${SETTLE}"
	screenshot login || verdict FAIL "the login screen is empty"
	# The password of answers-e2e.toml, typed.
	python3 - "${VM_WORK}/monitor" <<'PY'
import socket, sys, time
s = socket.socket(socket.AF_UNIX)
s.connect(sys.argv[1])
for key in [*"yoicore", "minus", *"test", "ret"]:
    s.sendall(f"sendkey {key}\n".encode())
    time.sleep(0.3)
PY
	sleep "${SETTLE}"
	screenshot password || true
	guest "pgrep -u tester -x ${process}" >/dev/null || verdict FAIL "the password does not open the session"
fi
root >>"${out}/setup.log" 2>&1 <<'SH' || verdict FAIL "greetd does not start (setup.log)"
set -ex
cat >> /etc/greetd/config.toml <<EOS
[initial_session]
command = "/usr/local/bin/test-session"
user = "tester"
EOS
rc-service greetd stop || true
rm -f /run/greetd.run
rc-service greetd start
SH

logs() {
	guest "cat /var/tmp/session.log" >"${out}/session.log" 2>&1 || true
	guest "ps -eo user,pid,ppid,comm,args --forest" >"${out}/ps.log" 2>&1 || true
	guest "sudo grep -h -e pam_openrc -e greetd -e elogind /var/log/auth.log /var/log/syslog; sudo dmesg | tail -60; sudo tail -80 /var/log/messages; ls -la /dev/dri; cat ~/.local/share/xorg/Xorg.0.log; loginctl" >"${out}/system.log" 2>&1 || true
	guest "sh -c 'cat /run/user/*/hypr/*/hyprland.log .local/state/advina/*.log'" >"${out}/compositor.log" 2>/dev/null || true
	guest cat terminal.log >"${out}/terminal.log" 2>&1 || true
}
pid=
for ((i = 0; i < 60; i += 3)); do
	pid=$(guest "pgrep -o -u tester -x ${process}" || true)
	[[ -z ${pid} ]] || break
	sleep 3
done
sleep "${SETTLE}"
ok=1
screenshot session || [[ ${bare} ]] || ok=0
if [[ ${x11} ]]; then
	guest "DISPLAY=:0 setsid -f xterm -fa DejaVuSansMono -e sh -c 'fastfetch; sleep 600' >terminal.log 2>&1" || true
else
	# shellcheck disable=SC2016 # expanded in the guest
	guest 'export XDG_RUNTIME_DIR=/run/user/$(id -u); cd $XDG_RUNTIME_DIR && export WAYLAND_DISPLAY=$(ls -d wayland-? | tail -1) && cd && setsid -f foot -e sh -c "fastfetch; sleep 600" >terminal.log 2>&1' || true
fi
sleep 12
screenshot terminal || ok=0
now=$(guest "pgrep -o -u tester -x ${process}" || true)
term=$(guest "pgrep -u tester -x $([[ ${x11} ]] && echo xterm || echo foot)" || true)
logs
if [[ -z ${pid} ]]; then
	verdict FAIL "${process} did not start (session.log)"
elif [[ ${now} != "${pid}" ]]; then
	verdict FAIL "${process} stopped or restarted (session.log)"
elif ((!ok)); then
	verdict FAIL "a screenshot is empty"
elif [[ -z ${term} ]]; then
	verdict FAIL "no window opens in the session (terminal.log)"
else
	verdict PASS "${process} runs, a terminal opens"
fi
