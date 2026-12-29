#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Publish a boot-tested build as releases of the public repository (architecture
# C54, docs/publishing.md):
#   - release iso-<date>: the ISO, SHA256SUMS (+ .asc), as a pre-release: the
#     install-test workflow marks it latest once all its tests pass (C103);
#   - releases "packages", "packages-2", ...: the binhost that installed
#     systems and the installer's desktop step use, merged with what other
#     builds published (pipeline/publish-binhost.sh).
#
# Usage: pipeline/publish-release.sh OUTDIR PKGDIR
# Environment:
#   GH_TOKEN        token with Contents: write on the releases repository
#   RELEASES_REPO   owner/name (default knsumed/yoicore-linux)
# Check: gh release view packages -R "$RELEASES_REPO" lists Packages and the binpkgs;
#        tools/tests/test_binhost_flat.py, tools/tests/test_binhost_shards.py.
set -euo pipefail

top=$(cd "$(dirname "$0")/.." && pwd)
die() { printf 'publish-release: %s\n' "$*" >&2; exit 1; }
msg() { printf '\033[1;37m>>>\033[0m %s\n' "$*"; }

out=${1:?usage: $0 OUTDIR PKGDIR} pkgdir=${2:?usage: $0 OUTDIR PKGDIR}
repo=${RELEASES_REPO:-knsumed/yoicore-linux}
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
"${top}/pipeline/publish-binhost.sh" "${pkgdir}"
unset YOI_SUBKEYS YOI_KEY_PASSPHRASE # only for the signature of the package lists

# --- ISO ------------------------------------------------------------------------------
tag=iso-${date}
notes="Live ISO of ${date}, boot-tested in BIOS and UEFI. Check it with: sha256sum --check SHA256SUMS"
[[ -f ${out}/SHA256SUMS.asc ]] ||
	notes+=$'\n\n'"Test build, not signed: the installer checks only SHA256SUMS, and packages are trusted over HTTPS from GitHub."
files=("${iso}" "${out}/SHA256SUMS")
[[ -f ${out}/SHA256SUMS.asc ]] && files+=("${out}/SHA256SUMS.asc")
if gh release view "${tag}" -R "${repo}" >/dev/null 2>&1; then
	# Same day, new ISO: untested again, so the ISO before it is offered meanwhile.
	# (Listing the releases lists the assets of the binhost too: GitHub times out.)
	previous=
	while read -r t; do
		[[ ${t} < ${tag} && $(gh api "repos/${repo}/releases/tags/${t}" --jq .prerelease) == false ]] || continue
		previous=${t}
		break
	done < <(gh api "repos/${repo}/git/matching-refs/tags/iso-" --jq '.[].ref | ltrimstr("refs/tags/")' | sort -r)
	gh release edit "${tag}" -R "${repo}" --prerelease
	[[ -z ${previous} ]] || gh release edit "${previous}" -R "${repo}" --latest
	gh release upload "${tag}" -R "${repo}" --clobber "${files[@]}"
else
	gh release create "${tag}" -R "${repo}" --title "yoiCore-linux ${date}" --prerelease --notes "${notes}" "${files[@]}"
fi
msg "published: https://github.com/${repo}/releases/tag/${tag}"
