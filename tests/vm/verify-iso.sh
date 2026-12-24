#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Check a downloaded release (test plan E2E-6): the ISO against SHA256SUMS
# and, when the release is signed, SHA256SUMS against the public key of this
# checkout (sec-keys/openpgp-keys-yoicore).
#
# Usage: tests/vm/verify-iso.sh DIR   (yoicore-*.iso, SHA256SUMS[, SHA256SUMS.asc])
# Exit:  0 when every check passed; without SHA256SUMS.asc the signature is
#        reported as SKIP.
set -euo pipefail

top=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "${1:?usage: $0 DIR}"
for iso in yoicore-*.iso; do
	awk '{print $2}' SHA256SUMS | grep -qxF -- "${iso}" || { echo "FAIL ${iso} is not in SHA256SUMS"; exit 1; }
done
sha256sum --check --strict SHA256SUMS || { echo "FAIL checksum"; exit 1; }
echo "PASS checksum"
if [[ ! -f SHA256SUMS.asc ]]; then
	echo "SKIP signature: no SHA256SUMS.asc, the ISO is not signed"
	exit 0
fi
home=$(mktemp -d)
trap 'gpgconf --homedir "${home}" --kill all 2>/dev/null || true; rm -rf "${home}"' EXIT
gpg --homedir "${home}" --batch --quiet --import "${top}"/repo/yoicore/sec-keys/openpgp-keys-yoicore/files/*.asc
gpg --homedir "${home}" --batch --verify SHA256SUMS.asc SHA256SUMS || { echo "FAIL signature"; exit 1; }
echo "PASS signature"
