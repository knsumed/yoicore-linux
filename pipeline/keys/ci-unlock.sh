#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Make the signing subkeys usable without a prompt on a throwaway build
# machine (CI runner, tests/ci/images-step.sh), architecture §9:
#   1. import subkeys-secret.asc (secret subkeys only; the master key is a
#      stub and stays offline with the maintainer);
#   2. let gpg-agent keep the passphrase (allow-preset-passphrase) and preset
#      it for every secret subkey, so Portage (binpkgs) and make-iso.sh
#      (SHA256SUMS) can sign unattended;
#   3. print "S-repo <fpr>", "S-pkg <fpr>" and "S-iso <fpr>" (creation order of
#      pipeline/keys/init-keys.sh: S-repo, S-pkg, S-iso).
#
# Usage: pipeline/keys/ci-unlock.sh SUBKEYS.asc PASSPHRASE-FILE
#        GNUPGHOME selects the keyring (default ~/.gnupg).
set -euo pipefail

sub=${1:?usage: ci-unlock.sh SUBKEYS.asc PASSPHRASE-FILE}
passfile=${2:?usage: ci-unlock.sh SUBKEYS.asc PASSPHRASE-FILE}
home=${GNUPGHOME:-${HOME}/.gnupg}
mkdir -p "${home}" && chmod 0700 "${home}"
export GNUPGHOME=${home}

grep -q -- '-----BEGIN PGP PRIVATE KEY BLOCK-----' "${sub}" ||
	{ echo "${sub}: not an armored secret key" >&2; exit 1; }

preset=
for p in /usr/libexec/gpg-preset-passphrase /usr/lib/gnupg/gpg-preset-passphrase \
	/usr/lib/gnupg2/gpg-preset-passphrase /usr/bin/gpg-preset-passphrase; do
	[[ -x ${p} ]] && { preset=${p}; break; }
done
[[ -n ${preset} ]] || { echo "gpg-preset-passphrase not found" >&2; exit 1; }

grep -qx 'allow-preset-passphrase' "${home}/gpg-agent.conf" 2>/dev/null ||
	echo 'allow-preset-passphrase' >> "${home}/gpg-agent.conf"
echo 'max-cache-ttl 86400' >> "${home}/gpg-agent.conf"
echo 'default-cache-ttl 86400' >> "${home}/gpg-agent.conf"
gpgconf --kill gpg-agent
gpg --batch --quiet --import "${sub}"

# Secret subkeys present (ssb, not ssb#/ssb>): fingerprint and keygrip, in order.
mapfile -t subs < <(gpg --batch --with-colons --with-keygrip --list-secret-keys |
	awk -F: '/^ssb:/ {want = 1; next}
	         want && /^fpr:/ {f = $10; next}
	         want && /^grp:/ {print f, $10; want = 0}')
((${#subs[@]} == 3)) || { echo "expected 3 secret subkeys, got ${#subs[@]}" >&2; exit 1; }
for s in "${subs[@]}"; do
	"${preset}" --preset "${s#* }" < "${passfile}"
done
# Check that signing works without a prompt.
echo test | gpg --batch --pinentry-mode error --local-user "${subs[1]%% *}!" --sign >/dev/null
echo "S-repo ${subs[0]%% *}"
echo "S-pkg ${subs[1]%% *}"
echo "S-iso ${subs[2]%% *}"
