#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Put the public key into sec-keys/openpgp-keys-yoicore (architecture §9):
# writes files/yoicore-<date>.asc and the matching ebuild, so the key ships in
# @system, the stage3 and the ISO.  Older versions are kept until the
# rotation is complete; remove them by hand after users have updated.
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
install -m 0644 "${pub}" "${pkg}/files/yoicore-${date}.asc"
latest=$(find "${pkg}" -maxdepth 1 -name '*.ebuild' | sort | tail -1)
new=${pkg}/openpgp-keys-yoicore-${date}.ebuild
[[ ${latest} == "${new}" ]] || cp "${latest}" "${new}"
echo "wrote ${pkg}/files/yoicore-${date}.asc and $(basename "${new}")"
