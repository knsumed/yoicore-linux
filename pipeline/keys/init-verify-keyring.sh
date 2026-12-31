#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Create the keyring Portage uses to verify binpkg signatures
# (BINPKG_GPG_VERIFY_GPG_HOME, architecture §9).  Portage verifies every
# binpkg it signs right after signing, and does so as "nobody", so the keyring:
#   - holds only the public key, with ultimate ownertrust on the master key;
#   - has an up-to-date trustdb (gpg --check-trustdb), else gpg reports
#     TRUST_UNDEFINED and Portage rejects the signature;
#   - is world-readable (directory 0755, files a+r).
# On clients the same layout lives in /etc/yoi/gnupg, for the installer
# (sec-keys/openpgp-keys-yoicore makes it).
#
# Usage: pipeline/keys/init-verify-keyring.sh PUBLIC.asc [DIR]
#        DIR defaults to /etc/portage/gnupg.  Re-running replaces DIR.
set -euo pipefail

pub=${1:?usage: init-verify-keyring.sh PUBLIC.asc [DIR]}
dir=${2:-/etc/portage/gnupg}

grep -q -- '-----BEGIN PGP PUBLIC KEY BLOCK-----' "${pub}" ||
	{ echo "${pub}: not an armored public key" >&2; exit 1; }
if grep -q -- 'PRIVATE KEY' "${pub}"; then
	echo "${pub}: contains secret key material; refusing" >&2; exit 1
fi

mkdir -p "$(dirname "${dir}")"
tmp=$(mktemp -d "${dir%/}.new.XXXXXX")
trap 'rm -rf "${tmp}"' EXIT
g() { gpg --homedir "${tmp}" --batch --quiet --no-tty "$@"; }

g --import "${pub}"
# Primary key fingerprints only (the "fpr" line right after each "pub" line).
mapfile -t primaries < <(g --with-colons --list-keys |
	awk -F: '$1=="pub"{want=1; next} $1=="fpr" && want {print $10; want=0}')
((${#primaries[@]})) || { echo "${pub}: no key found" >&2; exit 1; }
printf '%s:6:\n' "${primaries[@]}" | g --import-ownertrust
g --check-trustdb 2>/dev/null || true
gpgconf --homedir "${tmp}" --kill all 2>/dev/null || true

chmod 0755 "${tmp}"
chmod -R a+rX "${tmp}"
rm -rf "${dir}"
mv "${tmp}" "${dir}"
trap - EXIT
echo "verify keyring ready in ${dir}: ${primaries[*]}"
