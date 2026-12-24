#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# yoi 2 against Portage itself (architecture C50):
# 1. Portage's own gpkg code makes a package; yoi installs it into a
#    scratch root; Portage's vartree must then see it; yoi removes it.
# 2. Portage's `ebuild` runs the package's install scripts for yoi.
# 3. Portage signs a package with gpg (throwaway keys made here with
#    pipeline/keys/init-keys.sh, never the maintainer's); yoi must install it
#    with that key, and refuse it once a member of the package is altered or
#    the subkey is revoked.
#
# Usage: PORTAGE_SRC=/path/to/portage yoi2/tests/portage-compat.sh
# Needs: a Portage source checkout, python3, gpg, flock, and yoi built
# (cargo build --release in yoi2/).
set -euo pipefail

: "${PORTAGE_SRC:?set PORTAGE_SRC to a Portage source checkout}"
here=$(cd "$(dirname "$0")/.." && pwd)
yoi=${YOI:-${here}/target/release/yoi}
work=$(mktemp -d)
trap 'rm -rf "${work}"' EXIT

mkdir -p "${work}/img/usr/bin" "${work}/host" "${work}/root"
printf 'hi\n' > "${work}/img/usr/bin/hello"
chmod 755 "${work}/img/usr/bin/hello"
pkg=${work}/host/app-misc__hello-1-1.gpkg.tar

make_gpkg() {
	rm -f "${pkg}"
	PYTHONPATH=${PORTAGE_SRC}/lib python3 "${here}/tests/portage_gpkg.py" \
		"${work}/img" "${pkg}" "$@" 2> "${work}/portage.log" ||
		{ cat "${work}/portage.log" >&2; return 1; }
}

index() {
	printf 'ARCH: amd64\nREPO: yoicore\nTIMESTAMP: %s\nVERSION: 0\nYOI_RELEASE: host\n\nBUILD_ID: 1\nCPV: app-misc/hello-1\nPATH: %s\nSHA512: %s\nSIZE: %s\nSLOT: 0\n' \
		"${EPOCHSECONDS}" "$(basename "${pkg}")" "$(sha512sum "${pkg}" | cut -d' ' -f1)" "$(stat -c%s "${pkg}")" \
		> "${work}/host/Packages"
	# The package list, signed as pipeline/publish-binhost.sh does (C75).
	[[ -z ${list_key:-} ]] || gpg --batch --quiet --yes --local-user "${list_key}!" --armor --detach-sign \
		--output "${work}/host/Packages.asc" "${work}/host/Packages"
}

unverified=--unverified
y() { "${yoi}" --root "${work}/root" --yes ${unverified} "$@"; }

# 1. Unsigned package, binhost given by YOI_BINHOST.
make_gpkg
index
export YOI_BINHOST=file://${work}/host
y refresh > /dev/null
y install hello > /dev/null
grep -qx hi "${work}/root/usr/bin/hello"
ROOT=${work}/root/ PYTHONPATH=${PORTAGE_SRC}/lib python3 -c '
import os
import portage
vt = portage.db[os.environ["ROOT"]]["vartree"]
assert vt.dbapi.cpv_all() == ["app-misc/hello-1"], vt.dbapi.cpv_all()
assert vt.dbapi.aux_get("app-misc/hello-1", ["SLOT", "BUILD_ID"]) == ["0", "1"]
' 2> /dev/null
y remove hello > /dev/null
[[ ! -e ${work}/root/usr/bin/hello ]]
[[ -z $(ls -A "${work}/root/var/db/pkg/app-misc" 2> /dev/null) ]]
echo "portage-compat: unsigned PASS"

# 2. Install scripts: Portage's `ebuild` runs pkg_preinst on the unpacked
# image (a file it adds is merged and owned), then pkg_postinst, pkg_prerm and
# pkg_postrm on the vdb entry yoi wrote; ${T} is one for preinst and postinst,
# the replaced package learns the new version, another build of the installed
# version runs its own preinst, and env-update applies /etc/env.d (needs a Portage that runs on this
# bash: 3.0.84 wants bash 5.3).
cat > "${work}/hello-1.ebuild" << 'EBUILD'
EAPI=8
DESCRIPTION="yoi2 script test"
SLOT="0"
pkg_preinst() { echo pre > "${ED}/usr/bin/hello.pre" || die; echo first > "${T}/kept" || die; }
pkg_postinst() { echo "postinst ${ROOT}" > "${EROOT}/postinst.marker"; cp "${T}/kept" "${EROOT}/t.marker"; }
pkg_prerm() { [[ -e ${EROOT}/usr/bin/hello ]] && echo "by ${REPLACED_BY_VERSION}" > "${EROOT}/prerm.marker"; }
pkg_postrm() { [[ ! -e ${EROOT}/usr/bin/hello ]] && touch "${EROOT}/postrm.marker"; }
EBUILD
mkdir -p "${work}/img/etc/env.d"
echo 'YOI_COMPAT="applied"' > "${work}/img/etc/env.d/50hello"
export GPKG_PHASES="postinst postrm preinst prerm"
GPKG_EBUILD=${work}/hello-1.ebuild make_gpkg
index
mkdir -p "${work}/bin"
mkdir -p "${work}/tmp"
for tool in ebuild env-update; do
	# shellcheck disable=SC2016 # ${PORTAGE_TMPDIR...} is for the wrapper
	printf '#!/bin/sh\nPORTAGE_TMPDIR=${PORTAGE_TMPDIR:-%s} PYTHONPATH=%s/lib exec python3 %s/bin/%s "$@"\n' \
		"${work}/tmp" "${PORTAGE_SRC}" "${PORTAGE_SRC}" "${tool}" \
		> "${work}/bin/${tool}"
	chmod 755 "${work}/bin/${tool}"
done
export YOI_EBUILD=${work}/bin/ebuild
y refresh > /dev/null
y install hello > "${work}/scripts.log" 2>&1 || { cat "${work}/scripts.log" >&2; exit 1; }
if ! grep -qx pre "${work}/root/usr/bin/hello.pre" ||
	! grep -qx "postinst ${work}/root" "${work}/root/postinst.marker" ||
	! grep -qx first "${work}/root/t.marker" ||
	! grep -q "YOI_COMPAT='applied'" "${work}/root/etc/profile.env"; then
	cat "${work}/scripts.log" >&2
	exit 1
fi
sed -i 's/echo first/echo second/' "${work}/hello-1.ebuild"
GPKG_EBUILD=${work}/hello-1.ebuild make_gpkg
index
y refresh > /dev/null
y --reinstall install hello > "${work}/scripts.log" 2>&1 || { cat "${work}/scripts.log" >&2; exit 1; }
if ! grep -qx "by 1" "${work}/root/prerm.marker" || ! grep -qx second "${work}/root/t.marker"; then
	cat "${work}/scripts.log" >&2
	exit 1
fi
y remove hello > "${work}/scripts.log" 2>&1 || { cat "${work}/scripts.log" >&2; exit 1; }
[[ -e ${work}/root/prerm.marker && -e ${work}/root/postrm.marker && ! -e ${work}/root/usr/bin/hello.pre ]] ||
	{ cat "${work}/scripts.log" >&2; exit 1; }
[[ ! -e ${work}/root/var/db/pkg/app-misc/hello-1 ]]
unset YOI_EBUILD
echo "portage-compat: scripts PASS"

# 3. Package signed by Portage; binhost with verify-signature = true.
export GNUPGHOME=${work}/gnupg
mkdir -m 700 "${GNUPGHOME}"
"${here}/../pipeline/keys/init-keys.sh" --no-passphrase --out "${work}/keys" > /dev/null 2>&1
gpg --batch --quiet --import "${work}/keys/master-secret.asc"
master=$(sed -n 's/^master *//p' "${work}/keys/fingerprints.txt")
printf '%s:6:\n' "${master}" | gpg --batch --quiet --import-ownertrust # Portage checks what it signed
cp "${work}/keys/public.asc" "${work}/keyring.asc"
make_gpkg "$(sed -n 's/^S-pkg *//p' "${work}/keys/fingerprints.txt")!"
tar -tf "${pkg}" | grep -q 'hello-1/image.tar.zst.sig'
tar -xOf "${pkg}" hello-1/Manifest | grep -q 'BEGIN PGP SIGNED MESSAGE'
list_key=$(sed -n 's/^S-pkg *//p' "${work}/keys/fingerprints.txt")
index
unset YOI_BINHOST
unverified=
mkdir -p "${work}/root/etc/portage/binrepos.conf"
printf '[yoicore]\nsync-uri = file://%s\nverify-signature = true\n' "${work}/host" \
	> "${work}/root/etc/portage/binrepos.conf/yoicore.conf"
export YOI_KEYRING=${work}/keyring.asc
if out=$(y refresh 2>&1) && grep 'not signed' <<< "${out}" || ! grep -q "${work}/host" "${work}/root/var/cache/yoi/signed"; then
	echo "portage-compat: FAIL, the signature of the package list was not used: ${out}" >&2
	exit 1
fi
# Portage reads the same list.
PYTHONPATH=${PORTAGE_SRC}/lib python3 -c '
import sys
from portage.getbinpkg import PackageIndex
i = PackageIndex()
with open(sys.argv[1]) as f:
    i.read(f)
assert i.header["YOI_RELEASE"] == "host" and [p["CPV"] for p in i.packages] == ["app-misc/hello-1"], i.header
' "${work}/host/Packages" 2> /dev/null
sed 's/SLOT: 0/SLOT: 1/' -i "${work}/host/Packages"
if out=$(y refresh 2>&1); then
	echo "portage-compat: FAIL, an altered package list was accepted" >&2
	exit 1
fi
grep -q 'bad signature' <<< "${out}"
index
y refresh > /dev/null
y install hello > /dev/null
grep -qx hi "${work}/root/usr/bin/hello"
y remove hello > /dev/null

# The same package once its subkey (the second one, S-pkg) is revoked.
printf '%s\n' 'key 2' revkey y 1 '' y save |
	gpg --no-tty --quiet --pinentry-mode loopback --passphrase '' --command-fd 0 --status-fd 3 \
		--edit-key "${master}" 3> /dev/null 2>&1
gpg --batch --armor --export "${master}" > "${work}/revoked.asc"
if out=$(YOI_KEYRING=${work}/revoked.asc y install hello 2>&1); then
	echo "portage-compat: FAIL, a package of a revoked key was installed" >&2
	exit 1
fi
grep -q 'revoked' <<< "${out}"
[[ ! -e ${work}/root/usr/bin/hello ]]

# Alter the image inside the signed package: yoi must refuse it.
mkdir "${work}/x"
tar -xf "${pkg}" -C "${work}/x"
printf 'x' >> "${work}/x/hello-1/image.tar.zst"
(cd "${work}/x" && tar --format=ustar -cf "${pkg}" hello-1/gpkg-1 hello-1/metadata.tar.zst \
	hello-1/metadata.tar.zst.sig hello-1/image.tar.zst hello-1/image.tar.zst.sig hello-1/Manifest)
list_key= # gpg refuses to sign with the key revoked above
rm "${work}/host/Packages.asc"
index
y --unverified refresh > /dev/null
if out=$(y install hello 2>&1); then
	echo "portage-compat: FAIL, an altered signed package was installed" >&2
	exit 1
fi
grep -q 'does not match the signed Manifest' <<< "${out}"
[[ ! -e ${work}/root/usr/bin/hello ]]
echo "portage-compat: signed PASS"
