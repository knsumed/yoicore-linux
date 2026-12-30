#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Runs as root INSIDE an installed, signed system (test plan E2E-5, sent there
# by tests/vm/system-test.sh).  With the settings the ISO installed, yoi:
#   - refuses a package list with one changed byte;
#   - does not install a downloaded package with one changed byte;
#   - installs the published one.
# Exit: 0 all as expected, 1 otherwise.
set -euo pipefail

atom=app-misc/figlet # small, no dependency
binrepos=/etc/portage/binrepos.conf/yoicore.conf
work=$(mktemp -d /var/tmp/signature-check.XXXXXX)
cp -p "${binrepos}" "${work}/binrepos.conf"
# shellcheck disable=SC2317 # called by the EXIT trap
restore() {
	cp -p "${work}/binrepos.conf" "${binrepos}"
	rm -rf "${work}"
}
trap restore EXIT
ok() { echo "ok   $*"; }
die() { echo "FAIL $*"; exit 1; }
change_a_byte() { # file
	python3 - "$1" <<'PY'
import sys
with open(sys.argv[1], "r+b") as f:
    data = f.read()
    f.seek(len(data) // 2)
    f.write(bytes([data[len(data) // 2] ^ 1]))
PY
}

grep -qx 'verify-signature = true' "${binrepos}" || die "the signatures are not checked"
! grep -qx 'verify-signature = false' "${binrepos}" || die "the signatures of a part are not checked"
! compgen -G "/var/db/pkg/${atom}-[0-9]*" >/dev/null || die "${atom} is already installed"
yoi refresh || die "the published package lists are refused"
ok "the published package lists are signed"

# --- the package list ---------------------------------------------------------------
# What a server under someone else's control could send.
uri=$(sed -n '0,/^sync-uri = /s/^sync-uri = //p' "${binrepos}")
mkdir "${work}/packages"
for f in Packages Packages.asc; do curl -fsSL -o "${work}/packages/${f}" "${uri}/${f}"; done
printf '[yoicore]\nsync-uri = file://%s\nverify-signature = true\n' "${work}/packages" >"${binrepos}"
change_a_byte "${work}/packages/Packages"
if yoi refresh >"${work}/list.log" 2>&1; then
	cat "${work}/list.log"
	die "a changed package list is accepted"
fi
cat "${work}/list.log"
grep -qi signature "${work}/list.log" || die "the changed list was refused for another reason"
ok "a changed package list is refused"
cp -p "${work}/binrepos.conf" "${binrepos}"
yoi refresh

# --- the package --------------------------------------------------------------------
yoi --yes --download-only install "${atom}"
file=$(find /var/cache -name "*${atom#*/}-[0-9]*.gpkg.tar" | head -n 1)
[[ -n ${file} ]] || die "the download of ${atom} is not in /var/cache"
change_a_byte "${file}"
yoi --yes install "${atom}" 2>&1 | tee "${work}/install.log" || true # refused, or downloaded again
if compgen -G "/var/db/pkg/${atom}-[0-9]*" >/dev/null; then
	grep -q " downloaded ${atom}-" "${work}/install.log" || die "the changed package is installed"
else
	rm -f "${file}"
	yoi --yes install "${atom}" || die "the published package is refused"
fi
yoi check "${atom}" || die "${atom} is not what was published"
ok "a changed package is not installed, the published one is"
yoi --yes remove "${atom}"
