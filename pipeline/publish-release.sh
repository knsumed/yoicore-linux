#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Publish a boot-tested build to the public releases repository (architecture
# C54, docs/publishing.md):
#   - release iso-<date>: the ISO, SHA256SUMS (+ .asc), marked latest;
#   - release "packages": the binhost (flat binpkgs + Packages index,
#     tools/binhost_flat.py) that installed systems and the installer's
#     desktop step use (config/client/etc/portage/binrepos.conf).
#
# Usage: pipeline/publish-release.sh OUTDIR PKGDIR
# Environment:
#   GH_TOKEN        token with Contents: write on the releases repository
#   RELEASES_REPO   owner/name (default knsumed/yoicore-releases)
# Check: gh release view packages -R "$RELEASES_REPO" lists Packages and the binpkgs;
#        tools/tests/test_binhost_flat.py.
set -euo pipefail

top=$(cd "$(dirname "$0")/.." && pwd)
die() { printf 'publish-release: %s\n' "$*" >&2; exit 1; }
msg() { printf '\033[1;37m>>>\033[0m %s\n' "$*"; }

out=${1:?usage: $0 OUTDIR PKGDIR} pkgdir=${2:?usage: $0 OUTDIR PKGDIR}
repo=${RELEASES_REPO:-knsumed/yoicore-releases}
: "${GH_TOKEN:?GH_TOKEN is not set (docs/publishing.md)}"
command -v gh >/dev/null || die "missing gh"

iso=$(find "${out}" -maxdepth 1 -name 'yoicore-*-x86_64.iso' | sort | tail -1)
[[ -n ${iso} ]] || die "no ISO in ${out}"
name=${iso##*/}
date=${name#yoicore-} date=${date%%-*}
(cd "${out}" && sha256sum --check --quiet SHA256SUMS) || die "SHA256SUMS does not match"
# A GitHub release asset is at most 2 GiB.
(($(stat -c %s "${iso}") < 2147483648)) || die "${name} is over 2 GiB"

# --- binhost ------------------------------------------------------------------------
flat=$(mktemp -d)
trap 'rm -rf "${flat}"' EXIT
python3 "${top}/tools/binhost_flat.py" "${pkgdir}" "${flat}"
count=$(find "${flat}" -name '*.gpkg.tar' | wc -l)
((count < 1000)) || die "${count} binpkgs: a release holds at most 1000 assets"
gh release view packages -R "${repo}" >/dev/null 2>&1 ||
	gh release create packages -R "${repo}" --title "Binary packages (binhost)" --latest=false \
		--notes "Binhost of yoiCore-linux: Portage fetches Packages and the binpkgs listed in it."
have=$(mktemp)
gh release view packages -R "${repo}" --json assets --jq '.assets[].name' | sort > "${have}"
# Upload what is new (binpkg names carry their build id: an existing name is
# the same file), the index last so it never points at a missing asset.
new=()
while read -r f; do
	grep -qxF "${f}" "${have}" || new+=("${flat}/${f}")
done < <(find "${flat}" -name '*.gpkg.tar' -printf '%f\n' | sort)
msg "binhost: ${count} binpkgs, ${#new[@]} to upload"
for ((i = 0; i < ${#new[@]}; i += 20)); do
	gh release upload packages -R "${repo}" "${new[@]:i:20}"
done
gh release upload packages -R "${repo}" --clobber "${flat}/Packages"
# Drop binpkgs the index no longer lists.
while read -r f; do
	[[ ${f} == *.gpkg.tar && ! -e ${flat}/${f} ]] || continue
	gh release delete-asset packages "${f}" -R "${repo}" --yes
done < "${have}"
rm -f "${have}"

# --- ISO ------------------------------------------------------------------------------
tag=iso-${date}
notes="Live ISO of ${date}, boot-tested in BIOS and UEFI. Check it with: sha256sum --check SHA256SUMS"
[[ -f ${out}/SHA256SUMS.asc ]] ||
	notes+=$'\n\n'"Test build, not signed: it boots, but its installer refuses to install an unsigned system."
files=("${iso}" "${out}/SHA256SUMS")
[[ -f ${out}/SHA256SUMS.asc ]] && files+=("${out}/SHA256SUMS.asc")
if gh release view "${tag}" -R "${repo}" >/dev/null 2>&1; then
	gh release upload "${tag}" -R "${repo}" --clobber "${files[@]}"
else
	gh release create "${tag}" -R "${repo}" --title "yoiCore-linux ${date}" --latest --notes "${notes}" "${files[@]}"
fi
msg "published: https://github.com/${repo}/releases/tag/${tag}"
