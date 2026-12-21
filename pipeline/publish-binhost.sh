#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Merge a PKGDIR into the binhost: releases "packages", "packages-2", ... of
# the public repository (architecture C54), the shards that
# config/client/etc/portage/binrepos.conf lists.  tools/binhost_shards.py
# decides what goes where; this script talks to GitHub.  Order: every new
# binpkg first, then the indexes, then deletion of replaced binpkgs, so an
# index never lists a missing file.
#
# Usage: pipeline/publish-binhost.sh PKGDIR
# Environment: GH_TOKEN (Contents: write), RELEASES_REPO (default knsumed/yoicore-linux)
# Check: tools/tests/test_binhost_shards.py; after a run, each shard's
#        Packages lists only assets of that release.
set -euo pipefail

top=$(cd "$(dirname "$0")/.." && pwd)
die() { printf 'publish-binhost: %s\n' "$*" >&2; exit 1; }
msg() { printf '\033[1;37m>>>\033[0m %s\n' "$*"; }

pkgdir=${1:?usage: $0 PKGDIR}
repo=${RELEASES_REPO:-knsumed/yoicore-linux}
: "${GH_TOKEN:?GH_TOKEN is not set (docs/publishing.md)}"
command -v gh >/dev/null || die "missing gh"
[[ -f ${pkgdir}/Packages ]] || die "no Packages in ${pkgdir}"

mapfile -t shards < <(sed -n 's|^sync-uri = .*/releases/download/||p' \
	"${top}/config/client/etc/portage/binrepos.conf/yoicore.conf")
((${#shards[@]})) || die "no shard in binrepos.conf"

work=$(mktemp -d)
trap 'rm -rf "${work}"' EXIT
for s in "${shards[@]}"; do
	mkdir -p "${work}/remote/${s}"
	# A shard that does not exist yet is empty.
	curl -fsSL "https://github.com/${repo}/releases/download/${s}/Packages" \
		-o "${work}/remote/${s}/Packages" 2>/dev/null || rm -f "${work}/remote/${s}/Packages"
done
python3 "${top}/tools/binhost_shards.py" "${pkgdir}" "${work}/remote" "${work}/out" "${shards[@]}"

declare -A rid
for s in "${shards[@]}"; do
	gh release view "${s}" -R "${repo}" >/dev/null 2>&1 ||
		gh release create "${s}" -R "${repo}" --title "Binary packages (binhost, ${s})" --latest=false \
			--notes "Part of the yoiCore-linux binhost: Portage and yoi fetch Packages and the binpkgs listed in it (config/client/etc/portage/binrepos.conf)."
	rid[${s}]=$(gh api "repos/${repo}/releases/tags/${s}" --jq .id)
	# Upload what is new or differs: a rebuild can reuse a binpkg name with other bytes.
	gh api --paginate "repos/${repo}/releases/${rid[${s}]}/assets?per_page=100" \
		--jq '.[] | "\(.name) \(.digest // "")"' | sort > "${work}/${s}.have"
	new=()
	while read -r f; do
		grep -qxF "${f} sha256:$(sha256sum "${work}/out/${s}/${f}" | cut -d' ' -f1)" "${work}/${s}.have" ||
			new+=("${work}/out/${s}/${f}")
	done < <(find "${work}/out/${s}" -name '*.gpkg.tar' -printf '%f\n' | sort)
	msg "${s}: ${#new[@]} binpkgs to upload"
	for ((i = 0; i < ${#new[@]}; i += 20)); do
		gh release upload "${s}" -R "${repo}" --clobber "${new[@]:i:20}"
	done
done
for s in "${shards[@]}"; do
	gh release upload "${s}" -R "${repo}" --clobber "${work}/out/${s}/Packages"
done
for s in "${shards[@]}"; do
	while read -r f; do
		if [[ -n ${f} ]] && grep -q "^${f} " "${work}/${s}.have"; then
			gh release delete-asset "${s}" "${f}" -R "${repo}" --yes
		fi
	done < "${work}/out/${s}.delete"
done
msg "binhost: https://github.com/${repo}/releases/tag/${shards[0]} (+$((${#shards[@]} - 1)) shards)"
