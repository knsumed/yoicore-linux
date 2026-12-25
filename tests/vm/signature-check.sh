#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Runs as root INSIDE an installed, signed system (test plan E2E-5, sent there
# by tests/vm/system-test.sh).  With the settings the ISO installed:
#   - the recipes: the published commit passes, the same files in an unsigned
#     commit are refused and change nothing;
#   - binpkgs: a published package without its signatures and one with a changed
#     byte are refused; the untouched one, installed the same way, is accepted.
# Exit: 0 all as expected, 1 otherwise.
set -euo pipefail

atom=app-misc/figlet # small, no dependency
repo=/var/db/repos/yoicore conf=/etc/portage/repos.conf/yoicore.conf
binrepos=/etc/portage/binrepos.conf/yoicore.conf
work=$(mktemp -d /var/tmp/signature-check.XXXXXX)
chmod 755 "${work}" # Portage checks signatures as "nobody"
cp -p "${conf}" "${work}/repos.conf"
cp -p "${binrepos}" "${work}/binrepos.conf"
uri=$(sed -n 's/^sync-uri = //p' "${conf}")
# The owner of the checkout may be another user than root.
g() { git -c safe.directory='*' -C "${repo}" "$@"; }
# shellcheck disable=SC2317 # called by the EXIT trap
restore() {
	cp -p "${work}/repos.conf" "${conf}"
	cp -p "${work}/binrepos.conf" "${binrepos}"
	g remote set-url origin "${uri}"
	rm -rf "${work}"
}
trap restore EXIT
ok() { echo "ok   $*"; }
die() { echo "FAIL $*"; exit 1; }

# --- recipes ------------------------------------------------------------------
grep -qx 'sync-git-verify-commit-signature = true' "${conf}" || die "the commit signature is not checked"
emaint sync --repo yoicore 2>&1 | tee "${work}/sync.log" || die "the published recipes are refused"
grep -Eq 'Trusted signature found|signature is valid' "${work}/sync.log" || die "the sync reports no valid signature"
ok "the published recipes are signed"

before=$(g rev-parse HEAD)
g clone -q --bare --depth 1 "file://${repo}" "${work}/unsigned.git"
unsigned=$(git -C "${work}/unsigned.git" -c user.name=test -c user.email=test@test.invalid \
	commit-tree --no-gpg-sign -m unsigned 'HEAD^{tree}')
git -C "${work}/unsigned.git" update-ref refs/heads/recipes "${unsigned}"
chown -R --reference="${repo}" "${work}/unsigned.git"
sed -i "s|^sync-uri = .*|sync-uri = file://${work}/unsigned.git|" "${conf}"
g remote set-url origin "file://${work}/unsigned.git"
if emaint sync --repo yoicore >"${work}/sync.log" 2>&1; then
	die "an unsigned commit of the recipes is accepted"
fi
grep 'No valid signature found' "${work}/sync.log" ||
	{ cat "${work}/sync.log"; die "the sync of the unsigned commit failed for another reason"; }
[[ $(g rev-parse HEAD) == "${before}" ]] || die "the refused commit was checked out"
ok "an unsigned commit of the recipes is refused"

# --- binpkgs --------------------------------------------------------------------
installed() { compgen -G "/var/db/pkg/${atom}-[0-9]*" >/dev/null; }
! installed || die "${atom} is already installed"
emerge --color=n --getbinpkgonly --fetchonly --nodeps "${atom}" >"${work}/fetch.log" 2>&1 ||
	{ cat "${work}/fetch.log"; die "${atom} cannot be downloaded"; }
# On GitHub, and so in Portage's cache, the name is flat: category__name__file.
file=$(find /var/cache/binhost -name "*${atom#*/}-[0-9]*.gpkg.tar" | sort -V | tail -n 1)
[[ -n ${file} ]] || die "the download of ${atom} is not in /var/cache/binhost"
mkdir -p "${work}/signed/${atom}"
name=${file##*/} name=${name##*__}
# Files signed after their build are X.signed.gpkg.tar (C73); a local index needs X.gpkg.tar.
cp "${file}" "${work}/signed/${atom}/${name/%.signed.gpkg.tar/.gpkg.tar}"
python3 - "${work}" <<'PY' || die "the test packages cannot be made"
import io, sys, tarfile
from pathlib import Path

work = Path(sys.argv[1])
src = next((work / "signed").rglob("*.gpkg.tar"))
with tarfile.open(src) as t:
    files = [(m, t.extractfile(m).read()) for m in t.getmembers()]
assert any(m.name.endswith(".sig") for m, _ in files), f"{src.name} is not signed"


def unsigned(name, data):
    if name.endswith(".sig"):
        return None
    if name.endswith("/Manifest"):  # the text inside the clear signature
        lines = data.decode().splitlines(True)
        return "".join(l for l in lines if l.startswith("DATA ") and ".sig " not in l).encode()
    return data


def tampered(name, data):
    if "/image.tar" in name and not name.endswith(".sig"):
        middle = len(data) // 2
        return data[:middle] + bytes([data[middle] ^ 0xFF]) + data[middle + 1:]
    return data


for change in (unsigned, tampered):
    out = work / change.__name__ / src.relative_to(work / "signed")
    out.parent.mkdir(parents=True)
    with tarfile.open(out, "w") as t:
        for member, data in files:
            data = change(member.name, data)
            if data is not None:
                member.size = len(data)
                t.addfile(member, io.BytesIO(data))
PY
# A binhost with only this variant, and an index that matches it: what a
# server under someone else's control would send.
sed -n '1,/^verify-signature = true$/p' "${work}/binrepos.conf" >"${work}/one.conf"
grep -qx 'verify-signature = true' "${work}/one.conf" || die "the binhost is not set to verify signatures"
try() { # variant
	FEATURES=-binpkg-request-signature PKGDIR=${work}/$1 emaint binhost --fix >/dev/null 2>&1
	grep -q "^CPV: ${atom}-" "${work}/$1/Packages" || die "no index for the ${1} package"
	sed "s|^sync-uri = .*|sync-uri = file://${work}/$1|" "${work}/one.conf" >"${binrepos}"
	find /var/cache/binhost -name "*${atom#*/}-[0-9]*.gpkg.tar" -delete # else Portage takes that one
	emerge --color=n --oneshot --nodeps --getbinpkgonly "${atom}" >"${work}/$1.log" 2>&1
}
for variant in unsigned tampered; do
	if try "${variant}" || installed; then die "the ${variant} package is accepted"; fi
	grep 'GnuPG verification failed' "${work}/${variant}.log" ||
		{ cat "${work}/${variant}.log"; die "the ${variant} package failed for another reason"; }
	ok "the ${variant} package is refused"
done
{ try signed && installed; } || { cat "${work}/signed.log"; die "the signed package is refused"; }
ok "the signed package is installed"
emerge --color=n --unmerge "${atom}" >/dev/null 2>&1
