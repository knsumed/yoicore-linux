#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Wi-Fi of the installer on the live ISO (C96): two simulated cards, one is an
# access point; the installer's own code looks for it and connects.
#
# Usage: tests/vm/wifi-test.sh ISO
# Output: work/vm/wifi.log
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
iso=${1:?usage: $0 ISO}
log=${VM_WORK}/wifi.log socket=${VM_WORK}/wifi.sock
rm -f "${log}" "${socket}"
# shellcheck disable=SC2046 # argument lists printed by the helpers
qemu-system-x86_64 -name yoicore-wifi -machine q35 $(vm_accel_args) -smp "${VM_CPUS}" -m 4G \
	-cdrom "${iso}" -boot d -nic none -display none \
	-chardev socket,id=s0,path="${socket}",server=on,wait=off,logfile="${log}" -serial chardev:s0 &
qpid=$!
trap 'kill "${qpid}" 2>/dev/null || true' EXIT
vm_wait_serial "${log}" "login:" "$(vm_timeout 180)" "${qpid}" || vm_die "no login prompt"
script=$(base64 -w0 <<'SH'
modprobe mac80211_hwsim radios=2
sleep 3
ls /sys/class/net
# iwd can miss a card; the installer then starts it again, which would end our access point.
for i in 1 2 3; do
	! { iwctl device wlan0 show; iwctl device wlan1 show; } | grep "not found" || { rc-service iwd restart; sleep 3; }
done
iwctl device wlan1 set-property Mode ap
iwctl ap wlan1 start yoitest yoicore-test
PYTHONPATH=$(python3 -c 'import yoi_installer, os; print(os.path.dirname(os.path.dirname(yoi_installer.__file__)))') python3 - <<'PY'
import time
from yoi_installer import wifi
def timed(name, f, *a):
    t = time.monotonic(); r = f(*a); print(f"{name}: {r} in {time.monotonic() - t:.1f} s", flush=True); return r
ok = ("yoitest", "psk") in timed("first list", wifi.scan, "wlan0")
timed("second list", wifi.scan, "wlan0")
ok &= ("yoitest", "psk") in timed("search again", wifi.scan, "wlan0", True)
ok &= not timed("wrong password", wifi.connect, "wlan0", "yoitest", "not-this-one")
ok &= timed("connect", wifi.connect, "wlan0", "yoitest", "yoicore-test")
print("YOICORE-WIFI:", "OK" if ok else "FAILED")
raise SystemExit(not ok)
PY
if [ $? != 0 ]; then
	iwctl device list; iwctl adapter list; rc-service iwd status; rc-status default
	ps -eo pid,etimes,args | grep -E 'iwd|dbus|NetworkManager|dhcpcd'; rfkill; dmesg | tail -20
	rc-service iwd restart; sleep 3; iwctl device list
fi
echo "YOICORE-WIFI: END"
SH
)
sleep 3
printf 'root\r\n' | vm_monitor "${socket}"
sleep 3
printf 'echo %s | base64 -d | bash\r\n' "${script}" | vm_monitor "${socket}"
vm_wait_serial "${log}" "YOICORE-WIFI: END" "$(vm_timeout 180)" "${qpid}" || vm_die "no result"
grep -aE ' in [0-9.]+ s' "${log}"
grep -qa "YOICORE-WIFI: OK" "${log}" || vm_die "FAIL (see ${log})"
vm_msg "PASS"
