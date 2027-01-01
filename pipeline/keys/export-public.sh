#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Put the public key into sec-keys/openpgp-keys-yoicore (architecture §9):
# writes files/yoicore-<date>.asc and the matching ebuild, so the key ships in
# @system, the stage3 and the ISO.  Never delete an older files/yoicore-*.asc:
# the next renewal needs each of them (below).
#
# Usage: pipeline/keys/export-public.sh PUBLIC.asc [DATE]   (DATE: YYYYMMDD)
set -euo pipefail

top=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
pub=${1:?usage: export-public.sh PUBLIC.asc [YYYYMMDD]}
date=${2:-$(date -u +%Y%m%d)}
pkg=${top}/repo/yoicore/sec-keys/openpgp-keys-yoicore

grep -q -- '-----BEGIN PGP PUBLIC KEY BLOCK-----' "${pub}" ||
	{ echo "${pub}: not an armored public key" >&2; exit 1; }
if grep -q -- 'PRIVATE KEY' "${pub}"; then
	echo "${pub}: contains secret key material; refusing" >&2; exit 1
fi

mkdir -p "${pkg}/files"
# A renewal replaces the signature that binds a subkey, and packages signed
# before the date of the new one would be refused.  gpg keeps the older ones
# when each file is imported in turn, oldest first, but drops those that are
# already together in one file: hence all the files, and not only the last.
home=$(mktemp -d)
trap 'rm -rf "${home}"' EXIT
for f in "${pkg}"/files/yoicore-*.asc "${pub}"; do
	[[ ! -e ${f} ]] || gpg --homedir "${home}" --batch --quiet --import "${f}"
done
gpg --homedir "${home}" --batch --armor --export >"${home}/all.asc"
install -m 0644 "${home}/all.asc" "${pkg}/files/yoicore-${date}.asc"
latest=$(find "${pkg}" -maxdepth 1 -name '*.ebuild' | sort | tail -1)
new=${pkg}/openpgp-keys-yoicore-${date}.ebuild
[[ ${latest} == "${new}" ]] || cp "${latest}" "${new}"
echo "wrote ${pkg}/files/yoicore-${date}.asc and $(basename "${new}")"
