#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Create the yoiCore key hierarchy (architecture §9):
#   master key   certify-only, ed25519, no expiry   -> stays OFFLINE
#   S-repo       signing subkey, 1 year             -> commit of the branch recipes
#   S-pkg        signing subkey, 1 year             -> binpkgs (gpkg)
#   S-iso        signing subkey, 1 year             -> SHA256SUMS of ISO/stage3
#
# Writes into OUT (default: ./yoicore-keys-<date>, mode 0700):
#   master-secret.asc     full secret key: copy to offline media, then delete
#   subkeys-secret.asc    secret subkeys only: import on the build machine
#   public.asc            public key: goes into sec-keys/openpgp-keys-yoicore
#   revocation.asc        revocation certificate: store with the master key
#   fingerprints.txt      fingerprints of the master key and of each subkey
#
# Usage: pipeline/keys/init-keys.sh [--uid "yoiCore-linux release <...>"]
#                                   [--out DIR] [--no-passphrase]
# --no-passphrase is for tests only (test plan U-KEY-1).
set -euo pipefail

uid="yoiCore-linux release signing"
out="./yoicore-keys-$(date -u +%Y%m%d)"
nopass=0
while (($#)); do
	case $1 in
		--uid) uid=$2; shift 2 ;;
		--out) out=$2; shift 2 ;;
		--no-passphrase) nopass=1; shift ;;
		-h|--help) sed -n '4,21p' "$0"; exit 0 ;;
		*) echo "unknown option: $1" >&2; exit 1 ;;
	esac
done

[[ -e ${out} ]] && { echo "${out} exists; refusing to overwrite keys" >&2; exit 1; }
umask 077
mkdir -p "${out}"
GNUPGHOME=$(mktemp -d)
export GNUPGHOME
trap 'gpgconf --kill all >/dev/null 2>&1 || true; rm -rf "${GNUPGHOME}"' EXIT

pass=()
if ((nopass)); then
	pass=(--pinentry-mode loopback --passphrase "")
fi

gpg --batch "${pass[@]}" --quick-generate-key "${uid}" ed25519 cert never
fpr=$(gpg --batch --with-colons --list-keys "${uid}" | awk -F: '/^fpr:/ {print $10; exit}')
for _ in repo pkg iso; do
	gpg --batch "${pass[@]}" --quick-add-key "${fpr}" ed25519 sign 1y
done

# Subkeys in creation order: repo, pkg, iso.
mapfile -t subs < <(gpg --batch --with-colons --list-keys "${fpr}" |
	awk -F: '/^sub:/ {getline; print $10}')
((${#subs[@]} == 3)) || { echo "expected 3 subkeys, got ${#subs[@]}" >&2; exit 1; }

gpg --batch "${pass[@]}" --armor --export-secret-keys "${fpr}" > "${out}/master-secret.asc"
# The "!" suffix exports exactly that subkey; the master secret is replaced by a stub.
gpg --batch "${pass[@]}" --armor --export-secret-subkeys \
	"${subs[0]}!" "${subs[1]}!" "${subs[2]}!" > "${out}/subkeys-secret.asc"
gpg --batch --armor --export "${fpr}" > "${out}/public.asc"
cp "${GNUPGHOME}/openpgp-revocs.d/${fpr}.rev" "${out}/revocation.asc"
{
	echo "master  ${fpr}"
	echo "S-repo  ${subs[0]}"
	echo "S-pkg   ${subs[1]}"
	echo "S-iso   ${subs[2]}"
} > "${out}/fingerprints.txt"

cat "${out}/fingerprints.txt"
cat <<MSG

Next steps (architecture §9):
  1. copy ${out}/master-secret.asc and revocation.asc to offline media, then
     shred them here;
  2. on the build machine: gpg --import ${out}/subkeys-secret.asc
     and set BINPKG_GPG_SIGNING_KEY="$(sed -n 's/^S-pkg *//p' "${out}/fingerprints.txt")!";
  3. pipeline/keys/export-public.sh ${out}/public.asc  (updates the keyring ebuild).
MSG
