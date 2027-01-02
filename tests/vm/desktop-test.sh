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
# With --login the installer itself installs the desktop, as for a user who
# chooses it, and the password is typed at its login screen (GDM, SDDM, LightDM,
# tuigreet or advina's).  PASS: the desktop then runs as the user, in the active
# session of seat0, still the same process after SETTLE seconds, no screenshot
# is empty, and sound, Wi-Fi and Bluetooth work for the user without any setup:
# a sound plays on the card, the user joins a WPA network, the Bluetooth
# controller is on.  The devices are virtual (QEMU's sound card, the kernel's
# mac80211_hwsim and hci_vhci with BlueZ' btvirt): firmware is not tested.
# start.log: seconds from the kernel's start to the login screen, which comes
# before network, Bluetooth and printers; these must be up without any help.
#
# With --login --checkout the ISO installs only the base system, and the desktop
# steps of this checkout's installer run on it: for a desktop that the ISO's
# installer does not offer yet.
#
# With --login --installed nothing is installed: the disk that candidate-test.sh left is used.
#
# SLOW_GPU=SECONDS (with --login): the graphics driver takes that long to load,
# as on real computers.  LATE_GETTY=SECONDS: the text login of tty2 comes that
# long after the login screen, which must not have taken that console (C89).
#
# FLATPAK=1 (with --login): known programs of Flathub are installed by the user,
# without a password, and opened as the menu does (flatpak.log, app-*.png); the
# welcome program installs and updates one (flatpak-window.log).
# Needs VM_DISK=60G.
#
# Usage: tests/vm/desktop-test.sh [--login [--checkout | --installed]] DESKTOP ISO
# DESKTOP: a name of the table below (--login: without lxqt-wayland, which is
# not a choice of the installer; those after openbox: only with --login).
# Output: work/vm/desktop-<name>/{verdict.txt,*.png,*.log}
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

SETTLE=${SETTLE:-40}
login='' checkout='' installed=''
[[ ${1:-} != --login ]] || { login=1; shift; }
[[ ${1:-} != --checkout ]] || { checkout=1; shift; }
[[ ${1:-} != --installed ]] || { installed=1; shift; }
desktop=${1:?usage: $0 [--login [--checkout]] DESKTOP ISO} iso=${2:?usage: $0 [--login [--checkout]] DESKTOP ISO}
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
	lxqt-wayland) atoms="lxqt-base/lxqt-meta" process=kwin_wayland session=lxqt-wayland ;;
	i3) x11=1 atoms="x11-wm/i3 x11-misc/i3status" process=i3 session=i3 ;;
	openbox) x11=1 bare=1 atoms="x11-wm/openbox" process=openbox session=openbox ;;
	budgie) atoms='' process=labwc session='' ;;
	pantheon) atoms='' process=gala session='' ;;
	enlightenment) atoms='' process=enlightenment session='' ;;
	gnome-flashback) atoms='' process=gnome-flashback session='' ;;
	lxde) atoms='' process=lxsession session='' ;;
	dms) atoms='' process=dms session='' ;;
	swayfx) atoms='' process=sway session='' ;;
	river) bare=1 atoms='' process=river session='' ;;
	mango) bare=1 atoms='' process=mango session='' ;;
	miracle) bare=1 atoms='' process=miracle-wm session='' ;;
	dwl) bare=1 atoms='' process=dwl session='' ;;
	wayfire) atoms='' process=wayfire session='' ;;
	awesome) atoms='' process=awesome session='' ;;
	bspwm) bare=1 atoms='' process=bspwm session='' ;;
	dwm) bare=1 atoms='' process=dwm session='' ;;
	herbstluftwm) bare=1 atoms='' process=herbstluftwm session='' ;;
	notion) bare=1 atoms='' process=notion session='' ;;
	qtile) bare=1 atoms='' process=qtile session='' ;;
	spectrwm) bare=1 atoms='' process=spectrwm session='' ;;
	stumpwm) bare=1 atoms='' process=stumpwm session='' ;;
	xmonad) bare=1 atoms='' process=xmonad session='' ;;
	berry) bare=1 atoms='' process=berry session='' ;;
	blackbox) bare=1 atoms='' process=blackbox session='' ;;
	ctwm) bare=1 atoms='' process=ctwm session='' ;;
	cwm) bare=1 atoms='' process=cwm session='' ;;
	e16) atoms='' process=e16 session='' ;;
	fluxbox) bare=1 atoms='' process=fluxbox session='' ;;
	fvwm3) bare=1 atoms='' process=fvwm3 session='' ;;
	icewm) bare=1 atoms='' process=icewm session='' ;;
	jwm) bare=1 atoms='' process=jwm session='' ;;
	pekwm) bare=1 atoms='' process=pekwm session='' ;;
	windowmaker) bare=1 atoms='' process=wmaker session='' ;;
	*) vm_die "unknown desktop ${desktop}" ;;
esac
[[ ${login}${atoms} ]] || vm_die "${desktop} is tested with --login only"
# The process of the login screen that the installer gives it.
case $(PYTHONPATH=${VM_TOP}/installer python3 -c '
import sys; from yoi_installer.plan import DESKTOPS; print(DESKTOPS.get(sys.argv[1], (0, 0))[1])' "${desktop}") in
	gdm) greeter=gnome-shell ;;
	sddm) greeter=sddm-greeter-qt ;;
	lightdm) greeter=lightdm-gtk-gre ;;
	cosmic-greeter) greeter=cosmic-greeter ;;
	*) greeter=tuigreet ;;
esac
[[ ${desktop} != advina ]] || greeter=advina-composit
[[ ${desktop} != pantheon ]] || greeter=io.elementary.g # its greeter, 15 letters
[[ ${login}${desktop} != 1lxqt-wayland ]] || vm_die "the installer does not offer ${desktop}"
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

[[ ${installed} ]] || "${VM_TOP}/tests/vm/e2e-install.sh" --fs btrfs --firmware bios \
	--desktop "$([[ ${login} && ! ${checkout} ]] && echo "${desktop}" || echo none)" \
	--install-only --keep "${iso}" || verdict FAIL "the installation failed"

disk=${VM_WORK}/install-btrfs-bios.qcow2 key=${VM_WORK}/e2e_ed25519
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
	-device qemu-xhci -audiodev none,id=snd0 -device ich9-intel-hda -device hda-duplex,audiodev=snd0 \
	-serial file:"${out}/boot.log" \
	-global ICH9-LPC.noreboot=true \
	-monitor unix:"${VM_WORK}/monitor",server,nowait -daemonize -pidfile "${VM_WORK}/desktop.pid"
qpid=$(cat "${VM_WORK}/desktop.pid")
trap 'kill "${qpid}" "${xpid}" 2>/dev/null || true' EXIT

# One login for all commands: pam_openrc 0.64 loses count of logins that follow
# each other within a second, then stops the user's services (GNOME) at a logout.
VM_SSH_CONTROL=$(mktemp -u)
VM_SSH_TIMEOUT=2400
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

logs() {
	guest "cat /var/tmp/session.log" >"${out}/session.log" 2>&1 || true
	guest "ps -eo user,pid,ppid,comm,args --forest" >"${out}/ps.log" 2>&1 || true
	guest "sudo grep -h -e pam_openrc -e greetd -e elogind /var/log/auth.log /var/log/syslog; sudo dmesg | tail -60; sudo tail -80 /var/log/messages; ls -la /dev/dri; cat ~/.local/share/xorg/Xorg.0.log; loginctl" >"${out}/system.log" 2>&1 || true
	guest "sh -c 'cat /run/user/*/hypr/*/hyprland.log .local/state/advina/*.log'" >"${out}/compositor.log" 2>/dev/null || true
	guest cat terminal.log >"${out}/terminal.log" 2>&1 || true
}

wait_process() { # user|"" process: up to a minute, prints the PID
	local p i limit
	limit=$(vm_timeout 60)
	for ((i = 0; i < limit; i += 3)); do
		p=$(guest "pgrep -o ${1:+-u $1} -x $2" || true)
		[[ -z ${p} ]] || { echo "${p}"; return 0; }
		sleep 3
	done
	return 1
}
type_line() { # keys: then Enter
	printf 'sendkey %s\n' "$@" ret | vm_monitor "${VM_WORK}/monitor"
}
console() { # text: tuigreet shows it on its virtual terminal
	local i
	for ((i = 0; i < 20; i++)); do
		! guest "sudo cat /dev/vcs7" 2>/dev/null | grep -aq "$1" || return 0
		sleep 1
	done
	return 1
}
close_advina_welcome() { # it covers the windows and takes the keyboard
	[[ ${desktop} != advina ]] ||
		guest 'mkdir -p .config/advina; touch .config/advina/welcome-done; pkill -f "advina welcome"' || true
}
welcome() { # opens at the first login; looks for updates without a password, installs with one
	local i
	screenshot welcome >&2 || true
	close_advina_welcome
	# Enlightenment's own questions of the first login cover everything.
	[[ ${desktop} != enlightenment ]] || for ((i = 0; i < 15; i++)); do type_line; sleep 3; done
	guest "bash -s ${desktop}" >"${out}/welcome.log" 2>&1 <<'SH' || echo "welcome program"
. ./session-env.sh
. ./join-session.sh
set -x
bad=0
# The window managers start nothing by themselves.
case $1 in kde | gnome | xfce | cinnamon | mate | lxqt | budgie) pgrep -af 'yoi-welcome --first' || bad=1 ;; esac
# The volume keys work through this plugin of the panel.
[[ $1 != xfce ]] || pgrep -af panel/plugins/libpulseaudio || bad=1
[[ $1 != budgie ]] || { pgrep -x budgie-daemon && pgrep -f labwc-bridge; } || bad=1
[[ $1 != swayfx ]] || ! pgrep -ax swaynag || bad=1 # "errors in your config file"
[[ $1 != wayfire ]] || pgrep -x wf-panel || bad=1
pkill -f i3-config-wizard # it takes the keyboard until it is answered
pkill -f 'yoi-welcome --first' && sleep 1
yoi-welcome --first & # a second time: nothing
sleep 5
case $1 in kde | gnome | xfce | cinnamon | mate | lxqt | budgie) ! pgrep -f 'yoi-welcome --first' || bad=1 ;; esac
pkill -f 'yoi-welcome --first'
timeout 90 pkexec /usr/libexec/yoi-welcome-helper check </dev/null | tee check.json
python3 -c 'import json; a = json.load(open("check.json")); assert a["error"] == "" and a["running"] is None' || bad=1
sudo /usr/libexec/yoi-welcome-helper repair network || bad=1
sudo /usr/libexec/yoi-welcome-helper repair bluetooth || bad=1
# The window itself, as if two programs had been ticked.
cat >window.py <<'PY'
import glob, runpy, sys
W = runpy.run_path(glob.glob("/usr/lib/python-exec/python3*/yoi-welcome")[0])
if sys.argv[1] == "sound":
    print(W["SOUND"])
    sys.exit()
class Window(W["Window"]):
    def __init__(self):
        super().__init__()
        W["QTimer"].singleShot(2000, lambda: self.install(["app-misc/tmux", "app-text/tree"]))
W["main"].__globals__["Window"] = Window
sys.exit(W["main"](["apps"]))
PY
python3 -B window.py sound >sound.sh
sh sound.sh || bad=1
setsid -f python3 -B window.py install >welcome-window.log 2>&1 </dev/null
sleep 12
[[ ! -e /usr/bin/tmux ]] || bad=1 # never without a password
exit $bad
SH
	screenshot welcome-password >&2 || true
	type_line y o i c o r e minus t e s t
	for ((i = 0; i < 24; i++)); do
		sleep 5
		! guest 'test -e /usr/bin/tmux -a -e /usr/bin/tree' || break
	done
	((i < 24)) || echo "welcome program: installation"
	sleep 5
	screenshot welcome-installed >&2 || true
	guest 'cat welcome-window.log; . ./session-env.sh; yoi-welcome updates & sleep 10; pgrep -af window.py' >>"${out}/welcome.log" 2>&1 || echo "welcome program: window"
	screenshot welcome-updates >&2 || true
	guest 'pkill -f "window.py|yoi-welcome updates"; true'
}
hardware() { # prints what does not work
	local btvirt
	welcome
	# Before the sleep: they need the screen.
	case ${desktop} in
	kde) monitor; record; lock; sleep_lock sleep ;;
	gnome | cosmic | mate | xfce | lxqt | advina) sleep_lock lock; sleep_lock sleep ;;
	budgie | cinnamon | pantheon) sleep_lock sleep ;; # they do not listen to loginctl lock-sessions
	awesome | blackbox | bspwm | cwm | dwm | fluxbox | fvwm3 | herbstluftwm | icewm | jwm | openbox | pekwm | spectrwm | windowmaker | \
		xmonad | i3 | hyprland) lock ;;
	esac
	guest 'bash -s' >"${out}/sound.log" 2>&1 <<'SH' || echo sound
set -ex
export XDG_RUNTIME_DIR=/run/user/$(id -u)
wpctl status
wpctl inspect @DEFAULT_AUDIO_SINK@ | grep 'device.api = "alsa"'
volume=$(wpctl get-volume @DEFAULT_AUDIO_SINK@)
[[ ${volume} != *MUTED* && ${volume} != *': 0.00'* ]]
wpctl inspect @DEFAULT_AUDIO_SOURCE@ | grep 'device.api = "alsa"'
pactl info
timeout 20 pw-cat --playback /usr/share/sounds/freedesktop/stereo/complete.oga
SH
	controls
	guest 'bash -s' >"${out}/wifi.log" 2>&1 <<'SH' || echo Wi-Fi
set -ex
sudo modprobe mac80211_hwsim radios=2
sleep 5
nmcli device
read -r sta ap <<<"$(nmcli -t -f DEVICE,TYPE device | sed -n 's/:wifi$//p' | paste -sd' ')"
sudo nmcli connection add type wifi con-name ap ifname "$ap" ssid yoitest mode ap \
	ipv4.method manual ipv4.addresses 10.9.0.1/24 ipv6.method disabled \
	wifi.band bg wifi.channel 1 wifi-sec.key-mgmt wpa-psk wifi-sec.psk yoicore-test
sudo nmcli --wait 30 connection up ap
# From here as the user.
sleep 5
. ./join-session.sh
cat /proc/self/cgroup
nmcli general permissions
nmcli device wifi list ifname "$sta" --rescan yes
nmcli connection add type wifi con-name home ifname "$sta" ssid yoitest \
	ipv4.method manual ipv4.addresses 10.9.0.2/24 ipv6.method disabled \
	wifi-sec.key-mgmt wpa-psk wifi-sec.psk yoicore-test
nmcli --wait 60 connection up home
nmcli -g GENERAL.STATE connection show home | grep activated
SH
	guest 'bash -s' >"${out}/daily.log" 2>&1 <<'SH' || echo "printing, exFAT, swap, date, administrator password, lock screen, films or logs"
set -x
bad=0
swapon --show | grep zram || bad=1
[[ $(findmnt -no SOURCE --target /tmp) != *zram* ]] || bad=1
for s in avahi-daemon cupsd ipp-usb cronie; do rc-service "$s" status || bad=1; done
gdbus call --system --dest org.freedesktop.timedate1 --object-path /org/freedesktop/timedate1 \
	--method org.freedesktop.DBus.Properties.Get org.freedesktop.timedate1 Timezone || bad=1
for p in NTP CanNTP; do
	gdbus call --system --dest org.freedesktop.timedate1 --object-path /org/freedesktop/timedate1 \
		--method org.freedesktop.DBus.Properties.Get org.freedesktop.timedate1 $p | grep true || bad=1
done
findmnt -no PROPAGATION / | grep shared || bad=1
sudo /etc/cron.weekly/fstrim || bad=1
truncate -s 64M stick
mkfs.exfat stick && sudo mount -o loop stick /mnt && sudo umount /mnt || bad=1
grep mdns4_minimal /etc/nsswitch.conf || bad=1
# A window that asks for an administrator takes the user's own password.
(sleep 3; echo yoicore-test) | timeout 30 script -qec 'pkexec id' /dev/null | grep 'uid=0' || bad=1
# The lock screen checks the password without root.
printf 'yoicore-test\0' | /usr/sbin/unix_chkpwd tester nullok || bad=1
# A double click on a film or a song finds a program.
for t in video/mp4 video/x-matroska audio/mpeg audio/flac; do gio mime $t | grep '\.desktop' || bad=1; done
sudo /etc/cron.daily/logrotate || bad=1
# Lutris and Proton need many open files; pipx and uv install in ~/.local/bin.
. ./session-env.sh
bus=$(pgrep -u tester -x 'dbus-daemon|dbus-broker-la' | head -1)
grep -E 'open files +[0-9]+ +524288' /proc/"$bus"/limits || bad=1
# session-env.sh knows the shell of some desktops only; the bus of the others is started by the login.
[[ ":$PATH:" == *":$HOME/.local/bin:"* ]] || tr '\0' '\n' </proc/"$bus"/environ | grep "^PATH=.*$HOME/.local/bin:" ||
	{ echo "PATH=$PATH"; bad=1; }
# A printer of the network appears by itself and prints.
setsid -f ippeveprinter -n localhost -c /bin/true -p 8631 "Yoi printer" >printer.log 2>&1 </dev/null
for i in $(seq 30); do ! lpstat -e | grep Yoi || break; sleep 1; done
printer=$(lpstat -e | grep Yoi | head -1)
# A printer that has just been announced may still be unknown to the scheduler.
for i in 1 2 3 4 fail; do ! lp -d "$printer" /etc/os-release || break; sleep 3; done
[[ $i != fail ]] || bad=1
for i in $(seq 30); do ! lpstat -W completed -o | grep Yoi || exit $bad; sleep 1; done
lpstat -t; lpstat -e; cat printer.log; exit 1
SH
	guest 'bash -s' >"${out}/firewall.log" 2>&1 <<'SH' || echo firewall
# Another computer, in a network namespace: it reaches SSH and KDE Connect's
# port, and no other one, with IPv4 and IPv6; the user opens and closes a port.
set -x
bad=0
rc-service ufw status || bad=1
sudo ip netns add other
sudo ip link add fw0 type veth peer name fw1 netns other
sudo nmcli device set fw0 managed no
sudo ip addr add 10.77.0.1/24 dev fw0; sudo ip addr add fd77::1/64 dev fw0 nodad
sudo ip link set fw0 up
sudo ip -n other addr add 10.77.0.2/24 dev fw1; sudo ip -n other addr add fd77::2/64 dev fw1 nodad
sudo ip -n other link set fw1 up
setsid -f python3 -c '
import socket, time
l = [socket.create_server(("::", p), family=socket.AF_INET6, dualstack_ipv6=True) for p in (1760, 9999)]
time.sleep(90)' >/dev/null 2>&1 </dev/null
sleep 3
reach() { sudo ip netns exec other timeout 3 bash -c "</dev/tcp/$1/$2"; }
for a in 10.77.0.1 fd77::1; do
	reach $a 22 && reach $a 1760 || bad=1
	! reach $a 9999 || bad=1
	sudo ufw allow 9999/tcp && reach $a 9999 || bad=1
	sudo ufw delete allow 9999/tcp && ! reach $a 9999 || bad=1
done
sudo ufw status verbose
sudo ip link del fw0; sudo ip netns del other
exit $bad
SH
	btvirt=$(command -v btvirt) || { echo "Bluetooth (no btvirt: bluez-test-tools)"; return; }
	guest 'cat > btvirt && chmod +x btvirt' <"${btvirt}"
	guest 'bash -s' >"${out}/bluetooth.log" 2>&1 <<'SH' || echo Bluetooth
set -ex
rc-service bluetooth status
sudo modprobe hci_vhci
sudo setsid -f ./btvirt -l1 >btvirt.log 2>&1 </dev/null
sleep 8
cat btvirt.log
bluetoothctl list
bluetoothctl show | tee show
grep 'Powered: yes' show
# Headphones: the user's WirePlumber has told BlueZ that it plays their sound.
grep 'Audio Source' show # sends it to headphones
SH
	# A real USB stick: formatted, taken out, put in again.
	truncate -s 64M "${VM_WORK}/stick.img"
	stick() { printf 'drive_add 0 if=none,id=stick,format=raw,file=%s\ndevice_add usb-storage,id=usb,drive=stick,removable=on\n' \
		"${VM_WORK}/stick.img" | vm_monitor "${VM_WORK}/monitor"; }
	stick
	guest 'sleep 5; sudo mkfs.exfat -L YOISTICK /dev/disk/by-id/usb-QEMU*0:0; sync' >"${out}/stick.log" 2>&1 || true
	echo 'device_del usb' | vm_monitor "${VM_WORK}/monitor"
	sleep 3
	stick
	guest 'bash -s' >"${out}/sleep.log" 2>&1 <<'SH' || echo "USB sticks as the user, or sleep"
set -ex
. ./join-session.sh
# A stick, without a password.
# Some desktops open it by themselves.
sleep 5
stick=/dev/disk/by-label/YOISTICK
ls -l $stick
if ! mount | grep exfat && ! timeout 60 udisksctl mount -b "$stick" </dev/null; then
	ps -eo pid,user,stat,wchan:30,args --forest
	sudo sh -c 'for t in /proc/$(pgrep -x udisksd)/task/*; do cat $t/comm $t/stack; done; dmesg | tail -30'
	udisksctl info -b "$stick"
	loginctl show-session "$(loginctl show-seat seat0 -p ActiveSession --value)"
	exit 1
fi
mount | grep exfat
# Sleep, woken by the clock. The address of the power registers (40, 44), where
# the kernel feeds the watchdog: QEMU loses it in the sleep, hence "noreboot" above.
sudo setpci -s 1f.0 40.l 44.b || true
sudo rtcwake -m no -s 25
if p=$(pgrep -of 'advina bar'); then # as its Sleep button does, without the lock that this adds
	PATH=$(sudo cat "/proc/$p/environ" | tr '\0' '\n' | sed -n 's/^PATH=//p')
	systemctl is-active --quiet bluetooth.service
	systemctl suspend
else
	loginctl suspend
fi
sleep 30
sudo dmesg | grep 'PM: suspend exit'
pgrep -a '^(swaylock|i3lock|hyprlock)' >locked.log || true
s=$(loginctl show-seat seat0 -p ActiveSession --value) || echo "no seat: $?"
# Nobody: the second login screen of Pantheon could not use the dead graphics card.
[[ -z $s ]] || loginctl show-session "$s" -p Id -p Class -p Desktop -p LockedHint
pgrep -af 'kscreenlocker|screensaver|gtklock|advina-lock|gnome-shell' || true
timeout 60 sudo loginctl unlock-sessions || { # KDE asks for the password now; Miracle unlocks too
	ps -eo pid,user,stat,wchan:30,args --forest | grep -v '\[k'
	# Stuck in the kernel, as below; then sudo may hang too.
	[[ $(ps -o stat= -C elogind-daemon) != D* ]] || exit 0
	sudo sh -c 'for p in $(pgrep "elogind|dbus-daemon|loginctl|sudo"); do cat /proc/$p/comm /proc/$p/task/*/stack; ls -l /proc/$p/fd; done; dmesg | tail -40; tail -40 /var/log/messages'
	# The kernel waits for the virtual graphics card, which never comes back
	# from sleep: nothing more can be tested here.
	sudo sh -c 'cat /proc/$(pgrep -o elogind-daemon)/stack' | grep drm_ && exit 0
	exit 1
}
nmcli device
SH
	# Every desktop: still there when two turns of the 30 s watchdog are over?
	guest 'sudo setpci -s 1f.0 40.l 44.b; sudo dmesg | tail -40; sleep 70; cat /proc/uptime
		[[ '"${desktop}"' != wayfire ]] || pgrep -x wf-panel' >>"${out}/sleep.log" 2>&1 || echo "a restart after sleep"
	case ${desktop} in
	awesome | blackbox | bspwm | cwm | dwm | e16 | fluxbox | fvwm3 | herbstluftwm | icewm | jwm | openbox | pekwm | qtile | \
		spectrwm | windowmaker | xmonad | i3 | dwl | hyprland | labwc | mango | miracle | niri | river | scroll | sway | swayfx | wayfire)
		guest '[ -s locked.log ] && cat locked.log' >>"${out}/lock.log" 2>&1 || {
			echo "screen lock after sleep"
			guest 'ps -eo pid,lstart,args | grep -iE "lock|idle"; sudo dmesg | grep -iE "segf|trap|killed"; tail -40 ~/.local/share/yoi/*.log ~/session.log 2>/dev/null' >>"${out}/lock.log" 2>&1 || true
		}
		# X waits for the virtual graphics card, which does not come back from
		# sleep: i3lock and hyprlock were opened before it, see lock().
		if guest 'pgrep -x swaylock' >/dev/null; then
			type_line y o i c o r e minus t e s t
			guest "sleep 5; ! pgrep -a '^swaylock'" >>"${out}/lock.log" 2>&1 || {
				echo "unlocking after sleep"
				# Who stands still: the guest (boot.log goes on, or not) or QEMU?
				{
					qemu-system-x86_64 --version | head -1
					echo "runner image ${ImageVersion:-}"
					python3 -c 'import socket, sys, time
s = socket.socket(socket.AF_UNIX); s.settimeout(5); s.connect(sys.argv[1])
s.sendall(b"info status\ninfo registers\n"); time.sleep(2); print(s.recv(4096).decode())' "${VM_WORK}/monitor"
					top -H -b -n 1 -p "${qpid}" | head -20
				} >>"${out}/lock.log" 2>&1 || true
			}
		fi
		;;
	esac
}
# shellcheck disable=SC2016 # the guest expands them
controls() { # the keys of every keyboard, and a place to join a network or pair headphones
	local k want # not "key": guest() reads it
	press() { echo "sendkey $1" | vm_monitor "${VM_WORK}/monitor"; sleep 3; }
	volume() { guest 'XDG_RUNTIME_DIR=/run/user/$(id -u) wpctl get-volume @DEFAULT_AUDIO_SINK@'; }
	: >"${out}/controls.log" # then only appended to: several programs write in it
	{
		guest 'XDG_RUNTIME_DIR=/run/user/$(id -u) wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.40' || true
		for k in volumeup:'0\.(4[1-9]|[5-9])' volumedown:'0\.(3|40)' audiomute:MUTED audiomute:'[0-9]$'; do
			want=${k#*:}
			press "${k%%:*}" >&2
			volume | tee -a /dev/stderr | grep -qE "${want}" || echo "key ${k%%:*}" >&3
		done
		guest 'touch before-print' || true
		press print >&2
		[[ ${desktop} != niri ]] || press ret >&2 # its own choice of a region: the whole screen
		guest 'bash -s' >&2 <<'SH' || echo "key print" >&3
. ./session-env.sh
sleep 4
find ~ -newer before-print \( -name "*.png" -o -name "*.jpg" \) -not -path "*/.cache/*" | grep . ||
	pgrep -af 'spectacle|gnome-screenshot|xfce4-screensho|mate-screensho|screenshot|screengrab|slurp|satty|grim|scrot|maim|flameshot|ksnip' ||
	pgrep 'gnome-shell|enlightenment' # a window of their own: see controls.png
SH
		screenshot controls >&2 || true
		press esc >&2; press esc >&2
		guest 'pkill "spectacle|gnome-screensho|xfce4-screensho|mate-screenshot|screengrab"' || true
		[[ ${desktop} != gnome ]] || # "Power Off" of its menu: on the shell's own bus
			guest '. ./session-env.sh; gdbus call --session --dest org.gnome.SessionManager --object-path /org/gnome/SessionManager \
				--method org.gnome.SessionManager.CanShutdown' | tee -a /dev/stderr | grep -qE 'true|uint32 [1-3]' || echo "power off in the menu" >&3
		case ${desktop} in
		kde | gnome | cosmic | cinnamon | pantheon | advina | dms) ;; # in their own panel
		*) guest 'pgrep -af nm-applet' >&2 || echo "no window for Wi-Fi" >&3
			guest 'pgrep -af blueman-applet' >&2 || echo "no window for Bluetooth" >&3 ;;
		esac
	} 3>&1 >/dev/null 2>>"${out}/controls.log"
}

monitor() { # KDE's system monitor has its sensors, also at the second start
	guest 'bash -s' >"${out}/monitor.log" 2>&1 <<'SH' || echo "sensors of the system monitor"
. ./session-env.sh
# A copy of the page as older versions left it: it must not hide the page.
mkdir -p .local/share/plasma-systemmonitor
sed 's/processtable/applicationstable/' /usr/share/plasma-systemmonitor/overview.page >.local/share/plasma-systemmonitor/overview.page
setsid -f plasma-systemmonitor >systemmonitor.log 2>&1 </dev/null
sleep 15
cat systemmonitor.log
QT_QPA_PLATFORM=offscreen timeout 15 kstatsviewer --list | tee sensors.log
rc=0
for s in network/all/download $(grep -oE '"[a-z]+/[a-z/]+"' /usr/share/plasma-systemmonitor/overview.page | tr -d '"' | sort -u); do
	grep "^$s " sensors.log || { echo "missing: $s"; rc=1; }
done
pkill -x ksystemstats; sleep 1 # a service just started knows the network cards at once
QT_QPA_PLATFORM=offscreen timeout 15 kstatsviewer --list | grep '^network/' | grep -v '^network/all/' | grep '/network ' || { echo "missing: network cards"; rc=1; }
exit $rc
SH
	echo 'sendkey alt-f4' | vm_monitor "${VM_WORK}/monitor" # closing writes the page
	guest '. ./session-env.sh; sleep 5; ! pgrep plasma-systemmo || exit 1
		cat .local/share/plasma-systemmonitor/overview.page; ! grep -r applicationstable --include=*.page .local/share/plasma-systemmonitor || exit 1
		setsid -f plasma-systemmonitor >>systemmonitor.log 2>&1 </dev/null; sleep 15' >>"${out}/monitor.log" 2>&1 || echo "second start of the system monitor"
	screenshot monitor >&2 || true
	guest 'pkill plasma-systemmo; true'
}
sleep_lock() { # lock|sleep: the large desktops lock, the password opens
	local how=$1
	# sleep is the kernel's rehearsal: elogind and the desktop do all of it,
	# the virtual graphics card, which never comes back, stays on.
	guest "bash -s ${how}" >"${out}/${how}-lock.log" 2>&1 <<'SH' || echo "screen lock (${how})"
cat >is-locked.sh <<'EOS'
. ./session-env.sh
s=$(loginctl show-seat seat0 -p ActiveSession --value)
loginctl show-session "$s" -p LockedHint -p Class # Pantheon locks with a second login screen
pgrep -af '^(gtklock|advina lock)'
for d in cinnamon mate xfce; do
	! pgrep -f "$d.*-screensaver" >/dev/null ||
		gdbus call --session --timeout 9 --dest org.$d.ScreenSaver --object-path /org/$d/ScreenSaver --method org.$d.ScreenSaver.GetActive
done
[[ -z $(pgrep -x xscreensaver) ]] || xscreensaver-command -time
EOS
bash is-locked.sh
. ./join-session.sh
if [[ $1 == lock ]]; then
	sudo loginctl lock-sessions
	sleep 10
else
	trap 'echo none | sudo tee /sys/power/pm_test' EXIT
	echo freezer | sudo tee /sys/power/pm_test
	loginctl suspend
	sleep 15
	sudo dmesg | grep 'PM: suspend exit' || exit 1
fi
echo "== after"
bash is-locked.sh 2>&1 | tee after.log
[[ -n $(pgrep -x cosmic-comp) ]] || # tells nobody: see the pictures
	grep -qE '^LockedHint=yes|^Class=greeter|^[0-9]+ (gtklock|advina lock)|^\(true|screen locked' after.log
SH
	screenshot "${how}-lock" >&2 || true
	echo 'sendkey shift' | vm_monitor "${VM_WORK}/monitor"
	sleep 4
	type_line y o i c o r e minus t e s t
	sleep 8
	screenshot "${how}-unlocked" >&2 || true
	guest 'echo "== unlocked"; bash is-locked.sh 2>&1 | tee after.log
		! grep -qE "^LockedHint=yes|^Class=greeter|^[0-9]+ (gtklock|advina lock)|^\\(true|screen locked" after.log' >>"${out}/${how}-lock.log" 2>&1 || echo "the password after ${how}"
	guest 'sudo loginctl unlock-sessions' || true
}
lock() { # Super+L locks in KDE, the password opens; a link opens a program
	local locker='^(kscreenlocker_g|i3lock|hyprlock)' # not -f: it would find itself
	if [[ ${desktop} == kde ]]; then
		echo 'sendkey meta_l-l' | vm_monitor "${VM_WORK}/monitor"
	else
		guest 'sudo loginctl lock-sessions' || true
	fi
	guest "sleep 6; pgrep -a '${locker}'" >"${out}/lock.log" 2>&1 || echo "screen lock"
	screenshot lock >&2 || true
	type_line y o i c o r e minus t e s t
	guest "sleep 5; ! pgrep -a '${locker}'" >>"${out}/lock.log" 2>&1 || echo "unlocking"
	screenshot unlocked >&2 || true
	[[ ${desktop} != kde ]] || guest 'command -v kde-open kioclient5' >>"${out}/lock.log" 2>&1 || echo "kde-open"
	guest 'sudo loginctl unlock-sessions'
}
record() { # Super+Alt+R records the screen, and stops
	echo 'sendkey meta_l-alt-r' | vm_monitor "${VM_WORK}/monitor"
	sleep 8 # then KWin asks which screen: a click, or Enter
	echo 'sendkey ret' | vm_monitor "${VM_WORK}/monitor"
	sleep 12
	screenshot record >&2 || true
	echo 'sendkey meta_l-alt-r' | vm_monitor "${VM_WORK}/monitor"
	guest 'bash -s' >"${out}/record.log" 2>&1 <<'SH' || echo "screen recording"
sleep 10
ls /usr/lib/qt6/plugins/kwin/plugins
find ~ -type f -name 'Screencast*' -size +0 | tee recordings.log
frames=$(ffprobe -v error -count_packets -select_streams v -show_entries stream=codec_name,nb_read_packets -of csv=p=0 "$(head -1 recordings.log)" | tee /dev/stderr | cut -d, -f2)
((frames > 1)) # a still screen gives few
SH
}
flatpaks() { # prints what does not work
	local app bad=''
	# Nobody touches this computer: without a key now and then, it locks itself.
	while sleep 20; do echo 'sendkey shift' | vm_monitor "${VM_WORK}/monitor"; done >/dev/null 2>&1 &
	local awake=$!
	close_advina_welcome
	guest 'bash -s' >"${out}/flatpak.log" 2>&1 <<'SH' || bad+="installation "
. ./session-env.sh
set -ex
env | grep -E '^(XDG|WAYLAND|DISPLAY|DBUS|QT|GTK)' | sort
[[ ${XDG_DATA_DIRS} == */flatpak/exports/share* ]] # or the menu does not show them
flatpak remotes --columns=name,options
flatpak install -y --noninteractive flathub com.discordapp.Discord com.valvesoftware.Steam \
	com.spotify.Client com.visualstudio.code com.google.Chrome org.libreoffice.LibreOffice \
	org.videolan.VLC org.gnome.TextEditor com.obsproject.Studio
flatpak list --columns=application,branch,origin
flatpak update -y --noninteractive
df -h /
SH
	# The same from the window of the welcome program: installs without a
	# password, then updates a program put back to its version before.
	guest 'bash -s' >"${out}/flatpak-window.log" 2>&1 <<'SH' || bad+="welcome-program "
. ./session-env.sh
set -x
app=org.gnome.Mahjongg
pkill -f 'yoi-welcome --first'
cat >window.py <<'PY'
import glob, runpy, sys
W = runpy.run_path(glob.glob("/usr/lib/python-exec/python3*/yoi-welcome")[0])
class Window(W["Window"]):
    def __init__(self):
        super().__init__()
        do = self.update_all if sys.argv[1] == "update" else lambda: self.install(sys.argv[1:])
        W["QTimer"].singleShot(2000, do)
W["main"].__globals__["Window"] = Window
sys.exit(W["main"](["apps"]))
PY
setsid -f python3 -B window.py $app >welcome-window.log 2>&1 </dev/null
for i in $(seq 60); do ! flatpak info $app || break; sleep 5; done
for i in $(seq 60); do pgrep -x flatpak || break; sleep 5; done
cat welcome-window.log
pkill -f window.py
sleep 2
flatpak info --show-commit $app || exit 1
old=$(flatpak remote-info --log flathub $app | sed -n 's/^ *Commit: *//p' | sed -n 2p)
[[ $old ]] && sudo flatpak update -y --noninteractive --commit="$old" $app || exit 1
[[ $(flatpak info --show-commit $app) == "$old" ]] || exit 1
echo "$old" >old-commit
setsid -f python3 -B window.py update >welcome-window.log 2>&1 </dev/null
sleep 12
SH
	screenshot flatpak-password >&2 || true
	type_line y o i c o r e minus t e s t # for the packages of yoi, which come first
	guest 'bash -s' >>"${out}/flatpak-window.log" 2>&1 <<'SH' || bad+="welcome-program-update "
now() { flatpak info --show-commit org.gnome.Mahjongg; }
for i in $(seq 120); do [[ $(now) == "$(cat old-commit)" ]] || break; sleep 5; done
for i in $(seq 60); do pgrep -x flatpak || break; sleep 5; done
cat welcome-window.log
new=$(now)
echo "${new}"
[[ -s old-commit && ${new} && ${new} != "$(cat old-commit)" ]]
SH
	screenshot flatpak-updated >&2 || true
	guest 'pkill -f "[w]indow.py"; true'
	guest 'bash -s' >"${out}/portal.log" 2>&1 <<'SH' || bad+="portals "
. ./session-env.sh
set -x
bad=0
app() { flatpak run "$@"; }
portal() { app --command=gdbus org.gnome.TextEditor call --session --dest org.freedesktop.portal.Desktop --object-path /org/freedesktop/portal/desktop --method "org.freedesktop.portal.$@" || bad=1; }
portal Settings.ReadOne org.freedesktop.appearance color-scheme
portal Notification.AddNotification yoi "{'title': <'Flatpak'>, 'body': <'Hello'>}"
cat >choose.py <<'PY'
import time
from gi.repository import Gio, GLib
bus = Gio.bus_get_sync(Gio.BusType.SESSION)
print(bus.call_sync("org.freedesktop.portal.Desktop", "/org/freedesktop/portal/desktop",
    "org.freedesktop.portal.FileChooser", "OpenFile", GLib.Variant("(ssa{sv})", ("", "Open a file", {})), None, 0, -1))
time.sleep(40)
PY
setsid -f flatpak run --command=python3 org.gnome.TextEditor -u -c "$(cat choose.py)" >choose.log 2>&1 </dev/null
app --command=sh org.gnome.TextEditor -c 'fc-match sans; fc-match sans:lang=ja; ls /run/host/fonts | head -3; locale; ls /run/host/user-share 2>&1 | head -3'
app --command=sh org.videolan.VLC -c 'ls $XDG_RUNTIME_DIR/pulse/native && ls /dev/dri' || bad=1
xdg-mime query default x-scheme-handler/discord
cat choose.log
grep /request/ choose.log || bad=1
exit $bad
SH
	sleep 3
	screenshot portal >&2 || true
	for app in org.gnome.TextEditor org.videolan.VLC com.discordapp.Discord com.spotify.Client com.visualstudio.code \
		com.google.Chrome org.libreoffice.LibreOffice com.obsproject.Studio com.valvesoftware.Steam; do
		guest "bash -s ${app}" >"${out}/app-${app}.log" 2>&1 <<'SH' || true
. ./session-env.sh
open_app /var/lib/flatpak/exports/share/applications/$1.desktop >$1.log 2>&1 </dev/null
# Steam first downloads itself.
[[ $1 == *Steam ]] && sleep 240 || sleep 45
SH
		screenshot "app-${app}" >&2 || true
		guest "flatpak ps --columns=application | grep -x ${app}" >/dev/null || bad+="${app} "
		guest "cat ${app}.log; flatpak kill ${app}; sleep 3" >>"${out}/app-${app}.log" 2>&1 || true
	done
	if [[ ${desktop} == kde ]]; then
		guest 'bash -s' >"${out}/store.log" 2>&1 <<'SH' || true
. ./session-env.sh
setsid -f plasma-discover --search discord >discover.log 2>&1 </dev/null
sleep 40
cat discover.log
SH
		screenshot store >&2 || true
	fi
	guest 'bash -s' >"${out}/flatpak-user.log" 2>&1 <<'SH' || bad+="--user uninstall "
. ./session-env.sh
set -ex
flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak install --user -y --noninteractive flathub org.gnome.clocks
open_app ~/.local/share/flatpak/exports/share/applications/org.gnome.clocks.desktop
sleep 25
flatpak ps --columns=application | grep -x org.gnome.clocks
flatpak kill org.gnome.clocks
# Another browser is there now: Firefox stays the default, and the login has
# opened the keyring for the programs that keep a password.
gio mime x-scheme-handler/https | head -1 | grep firefox
if pgrep -u tester gnome-keyring; then
	gdbus call --session --dest org.freedesktop.secrets --object-path /org/freedesktop/secrets/collection/login \
		--method org.freedesktop.DBus.Properties.Get org.freedesktop.Secret.Collection Locked | grep false
fi
flatpak uninstall -y --noninteractive com.spotify.Client
[[ ! -e /var/lib/flatpak/exports/share/applications/com.spotify.Client.desktop ]]
SH
	kill "${awake}" || true
	[[ -z ${bad} ]] || echo "Flatpak: ${bad}"
}
start_times() { # the login screen comes first, the services behind it follow by themselves
	guest "bash -s ${greeter}" <<'SH'
since() { awk -v n="$1" '{ printf "%s %.1f\n", n, $22 / 100 }' "/proc/$(pgrep -o -x "$1")/stat"; }
bad=0
echo "seconds from the start of the kernel to the start of:"
screen=$(since "$(ps -o comm= -p "$(pgrep -o -x 'sddm|gdm|lightdm|greetd')")")
echo "${screen}"
since "$1"
for p in NetworkManager bluetoothd cupsd avahi-daemon; do
	for ((i = 0; i < 60; i++)); do ! pgrep -x "$p" >/dev/null || break; sleep 1; done
	t=$(since "$p") && echo "$t" || { echo "$p does not run"; bad=1; continue; }
	awk -v a="${screen#* }" -v b="${t#* }" 'BEGIN { exit a > b }' || { echo "the login screen waited for $p"; bad=1; }
done
nm-online -q -t 60 || { echo "no network"; bad=1; }
for s in NetworkManager bluetooth cupsd; do
	for ((i = 0; i < 30; i++)); do ! rc-service "$s" status >/dev/null || break; sleep 1; done
	rc-service "$s" status || bad=1
done
exit $bad
SH
}
login_test() {
	local pid="" now session missing attempt i late=""
	fail() {
		logs
		guest "sudo sh -c 'tail -n 200 /var/log/lightdm/*.log /var/log/sddm.log /var/log/gdm/* /home/tester/.xsession-errors /home/tester/.local/share/sddm/*.log; cat /etc/greetd/config.toml /etc/conf.d/display-manager; rc-status -a; fgconsole; cat /dev/vcs1 /dev/vcs7; dmesg | grep -iE \"drm|fb\"'" >"${out}/login.log" 2>&1 || true
		verdict FAIL "$1"
	}
	wait_process "" "${greeter}" >/dev/null ||
		fail "the login screen, ${greeter}, does not start (login.log)"
	start_times >"${out}/start.log" 2>&1 || late=1
	cat "${out}/start.log"
	[[ -z ${late} ]] || fail "the login screen is not first, or a service behind it does not start (start.log)"
	if [[ ${greeter} == tuigreet ]]; then
		console "Username" || fail "tuigreet does not ask for a name"
		for ((i = 0; i < 20; i++)); do ! MIN_COLOURS=2 screenshot login || break; sleep 1; done
		# The text is on its terminal (above): QEMU sometimes does not show it.
		((i < 20)) || vm_msg "the picture of the login screen is black"
	else
		for ((i = 0; i < 20; i++)); do ! screenshot login || break; sleep 3; done
		((i < 20)) || fail "the login screen is empty"
		sleep 10 # painted is not yet ready for keys
		screenshot login || fail "the login screen is empty"
	fi
	# Twice at most: pam_faillock locks the user at the third wrong password.
	for attempt in 1 2; do
		vm_msg "typing the password, attempt ${attempt}"
		if [[ ${greeter} == tuigreet ]]; then
			((attempt > 1)) || type_line t e s t e r
			console "Password" || fail "tuigreet does not ask for the password"
		elif [[ ${desktop} == gnome && ${attempt} == 1 ]]; then
			type_line # chooses the user, the only one
			sleep 5
		fi
		# yoicore-test, the password of answers-e2e.toml
		type_line y o i c o r e minus t e s t
		sleep 2
		MIN_COLOURS=2 screenshot "password-${attempt}" || true
		! pid=$(wait_process tester "${process}") || break
	done
	[[ ${pid} ]] || fail "the password does not start ${process} (login.log)"
	# OpenRC's script that starts GNOME has the same name, for a moment.
	sleep 5
	pid=$(guest "pgrep -o -u tester -x ${process}") || fail "${process} stopped at once (login.log)"
	sleep "${SETTLE}"
	screenshot session || [[ ${bare} ]] || fail "the desktop's screenshot is empty"
	now=$(guest "pgrep -o -u tester -x ${process}" || true)
	[[ ${now} == "${pid}" ]] || fail "${process} stopped or restarted (login.log)"
	# shellcheck disable=SC2016 # expanded in the guest
	session=$(guest 'for s in $(loginctl list-sessions --no-legend | awk "{print \$1}"); do
		loginctl show-session "$s" -p Name -p Seat -p Type -p Active | sort | paste -sd" "; done')
	echo "${session}" >"${out}/sessions.log"
	session=$(grep "Active=yes Name=tester Seat=seat0" "${out}/sessions.log") ||
		fail "the user has no active session on seat0 (sessions.log)"
	guest 'cat > join-session.sh' <<'SH'
# polkit lets a user at the computer change the network, not one that comes in
# over SSH: go into the desktop's session.
session=$(loginctl show-seat seat0 -p ActiveSession --value)
leader=$(loginctl show-session "${session}" -p Leader --value)
while IFS=: read -r _ name path; do
	[[ ${name} == name=* ]] || [[ -z ${name} ]] || continue
	for root in "/sys/fs/cgroup/${name#name=}" /sys/fs/cgroup/unified /sys/fs/cgroup; do
		[[ ! -e ${root}${path}/cgroup.procs ]] ||
			{ echo $$ | sudo tee "${root}${path}/cgroup.procs"; break; }
	done
done <"/proc/${leader}/cgroup"
SH
	guest 'cat > session-env.sh' <<'SH'
# The surroundings of the program that shows the menu.
. ./join-session.sh >/dev/null
for p in plasmashell gnome-shell xfce4-panel cinnamon mate-panel lxqt-panel cosmic-panel budgie-panel advina-composit; do
	pid=$(pgrep -o -u tester -x $p) && break
done
while IFS= read -r -d '' v; do export "$v"; done < <(tr '\n' ' ' </proc/$pid/environ)
# gnome-shell drops this one when it is ready; loginctl would write to it until it is full, then hang.
unset NOTIFY_SOCKET
for x in $(pgrep -u tester); do
	[[ $x == "$pid" ]] || ! grep -qz '^NOTIFY_SOCKET=' /proc/$x/environ 2>/dev/null || echo "NOTIFY_SOCKET in $(tr '\0' ' ' </proc/$x/cmdline)"
done
# A compositor does not have its own display in its first environment.
for v in WAYLAND_DISPLAY DISPLAY XAUTHORITY; do
	[[ -n ${!v:-} ]] || for pid in $(pgrep -u tester); do
		x=$(tr '\0' '\n' 2>/dev/null </proc/$pid/environ | sed -n "s/^$v=//p")
		[[ -z $x ]] || { export "$v=$x"; break; }
	done
done
# "gio launch" ends before the bus has started a DBusActivatable program, which
# then opens nothing: call it as a menu does, which stays.
open_app() { # desktop file
	local id=${1##*/}; id=${id%.desktop}
	if [[ -e /usr/share/dbus-1/services/$id.service ]]; then
		setsid -f flatpak run "$id" # GNOME has the same program: it would answer
	elif grep -qx DBusActivatable=true "$1"; then
		gdbus call --session --dest "$id" --object-path "/${id//./\/}" \
			--method org.freedesktop.Application.Activate '{}'
	else
		setsid -f gio launch "$1"
	fi
}
SH
	missing=$(if [[ ${FLATPAK:-} ]]; then
		flatpaks
	else
		hardware
	fi | paste -sd,)
	logs
	[[ -z ${missing} ]] || fail "does not work without setup: ${missing} (sound.log, wifi.log, daily.log, bluetooth.log, sleep.log)"
	verdict PASS "${greeter} lets the user in, ${process} runs (${session##* }, attempt ${attempt})"
}

restart() {
	local boot now i
	boot=$(guest cat /proc/sys/kernel/random/boot_id)
	guest "sudo reboot" || true
	for ((i = 0; i < 40; i++)); do
		sleep 5
		now=$(timeout 20 ssh -p "${port}" -i "${key}" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
			-o LogLevel=ERROR -o ConnectTimeout=10 -o BatchMode=yes tester@127.0.0.1 cat /proc/sys/kernel/random/boot_id) || now=
		[[ -z ${now} || ${now} == "${boot}" ]] || break
	done
	((i < 40)) || verdict FAIL "no SSH after a restart"
	VM_SSH_CONTROL=$(mktemp -u) # the old connection is gone
}

vm_wait_serial "${out}/boot.log" "login:" "$(vm_timeout 180)" "${qpid}" || verdict FAIL "no login prompt"
vm_wait_ssh "${port}" "${key}" tester "$(vm_timeout 60)" || verdict FAIL "no SSH"
guest "echo yoicore-test | sudo -S -p '' sh -c 'echo \"tester ALL=(ALL) NOPASSWD: ALL\" > /etc/sudoers.d/test'"
if [[ ${checkout} ]]; then
	vm_msg "installing ${desktop} with this checkout's installer"
	tar -C "${VM_TOP}/installer" -cz yoi_installer | guest "sudo tar -xzC /root --no-same-owner"
	tar -C "${VM_TOP}/repo/yoicore" -cz sets | guest "sudo tar -xzC /usr/share/yoicore/repo --no-same-owner"
	# Its own mount namespace: nothing is left mounted at the reboot.
	guest sudo unshare --mount bash -s "${desktop}" >"${out}/install.log" 2>&1 <<'SH' || { logs; verdict FAIL "the desktop does not install (install.log)"; }
set -ex
mkdir /mnt/yoicore
mount --bind / /mnt/yoicore
for d in dev proc sys run; do mount --rbind /$d /mnt/yoicore/$d; done
cd /root
python3 - "$1" <<'PY' || { cat /root/steps.log; exit 1; }
import sys
from pathlib import Path
from yoi_installer.executor import Executor
from yoi_installer.plan import InstallPlan, User
from yoi_installer.steps import _desktop_steps
plan = InstallPlan(disk="/dev/vda", desktop=sys.argv[1], user=User("tester", password="unused"))
steps = [s for s in _desktop_steps(plan, plan.target) if "/etc/resolv.conf" not in s.argv]
Executor(Path("/root/steps.log")).execute(steps)
PY
yoi --yes update # the ISO can be older than the desktop: wallpaper, welcome program
[[ -e /usr/share/backgrounds/yoicore.png ]]
rc-update del dhcpcd default
sync
SH
	restart
fi
if [[ ${login} ]]; then
	if [[ ${SLOW_GPU:-} ]]; then
		vm_msg "again with a graphics driver that takes ${SLOW_GPU} s"
		guest "echo 'install virtio_gpu sleep ${SLOW_GPU}; modprobe --ignore-install virtio_gpu' | sudo tee /etc/modprobe.d/slow.conf && sync"
		restart
	fi
	if [[ ${LATE_GETTY:-} ]]; then
		vm_msg "again with a text login on tty2 that starts ${LATE_GETTY} s late"
		guest "sudo sed -i \"s|^c2:.*|c2:2345:respawn:/bin/sh -c 'sleep ${LATE_GETTY}; exec /sbin/agetty 38400 tty2 linux'|\" /etc/inittab && grep ^c2 /etc/inittab && sync"
		restart
	fi
	login_test
	exit
fi

# The binhost list of this checkout: the ISO can be older.
sed 's/^verify-signature = true/verify-signature = false/' \
	"${VM_TOP}/config/client/etc/portage/binrepos.conf/yoicore.conf" |
	guest "sudo tee /etc/yoi/binrepos.conf/yoicore.conf >/dev/null"
vm_msg "installing ${atoms}"
# shellcheck disable=SC2086 # a list
root ${atoms} >"${out}/install-packages.log" 2>&1 <<'SH' || verdict FAIL "the packages do not install (install-packages.log)"
set -e
touch /root/before
# A binhost index is missing for some seconds while a new one is published.
binary() {
	for _ in 1 2 3; do
		yoi --yes install "$@" && return
		sleep 30
	done
	return 1
}
# iso-20261223: D-Bus cannot start services (elogind), its helper has LFS's group.
if [ "$(stat -c %G /usr/libexec/dbus-daemon-launch-helper)" != messagebus ]; then
	binary --reinstall sys-apps/dbus
fi
yoi refresh && binary "$@"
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
# As the installer does: "input" for the login screen only, not for the user.
for g in seat video; do ! getent group $g || usermod --append --groups $g tester; done
for g in seat video input; do ! getent group $g || usermod --append --groups $g greetd; done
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
	printf 'sendkey %s\n' y o i c o r e minus t e s t ret | vm_monitor "${VM_WORK}/monitor"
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
