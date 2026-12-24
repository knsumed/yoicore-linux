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
# Environment: GH_TOKEN (Contents: write), RELEASES_REPO (default knsumed/yoicore-linux),
#   KEEP_PUBLISHED=1 (equivalent builds do not replace published ones)
# Publishers run one at a time: the tag "binhost-lock" is the lock.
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

# Wait for the hourly API quota (all jobs share it): running out in the middle
# of an upload loses the build.  Reading the quota is free.
quota() {
	local left reset
	while read -r left reset < <(gh api rate_limit --jq '.resources.core | "\(.remaining) \(.reset)"' 2>/dev/null) &&
		[[ ${left} =~ ^[0-9]+$ && ${reset} =~ ^[0-9]+$ ]] && ((left < 200)); do
		msg "API quota used up: waiting until $(date -u -d "@${reset}" +%R) UTC"
		sleep $((reset > EPOCHSECONDS ? reset - EPOCHSECONDS + 5 : 30))
	done
}
retry() {
	local n
	for n in 1 2 3 4 5; do
		quota
		"$@" && return
		msg "attempt ${n} failed: $1 $2 ${3:-}"
		sleep $((n * 30))
	done
	return 1
}

mapfile -t shards < <(sed -n 's|^sync-uri = .*/releases/download/||p' \
	"${top}/config/client/etc/portage/binrepos.conf/yoicore.conf")
((${#shards[@]})) || die "no shard in binrepos.conf"

work=$(mktemp -d)
trap 'rm -rf "${work}"' EXIT

# --- lock: creating a ref is atomic; it points at a tag object naming its run ---
lock_ref=repos/${repo}/git/ref/tags/binhost-lock
lock_refs=repos/${repo}/git/refs
quota
lock_sha=$(gh api "repos/${repo}/git/tags" -f tag=binhost-lock \
	-f message="${GITHUB_RUN_ID:-local}" -f type=commit \
	-f object="$(gh api "repos/${repo}/commits/HEAD" --jq .sha)" --jq .sha)
holder() { # empty when there is no lock (gh prints the error body on stdout)
	local h
	if h=$(gh api "${lock_ref}" --jq .object.sha 2>/dev/null); then echo "${h}"; fi
}
unlock() {
	rm -rf "${work}"
	[[ $(holder) != "${lock_sha}" ]] || retry gh api -X DELETE "${lock_refs}/tags/binhost-lock"
}
locked=0
# A publisher ahead may wait an hour for the quota.
for ((i = 0; i < 100; i++)); do
	quota
	if gh api "${lock_refs}" -f ref=refs/tags/binhost-lock -f sha="${lock_sha}" >/dev/null 2>&1; then
		trap unlock EXIT
		sleep 5 # another waiter may have removed this lock instead of a dead run's
		if [[ $(holder) == "${lock_sha}" ]]; then locked=1; break; fi
	fi
	h=$(holder)
	run=$([[ -z ${h} ]] || gh api "repos/${repo}/git/tags/${h}" --jq .message 2>/dev/null || true)
	if [[ ${run} =~ ^[0-9]+ ]] &&
		[[ $(gh api "repos/${repo}/actions/runs/${BASH_REMATCH[0]}" --jq .status 2>/dev/null) == completed ]]; then
		msg "removing the lock of finished run ${BASH_REMATCH[0]}"
		[[ $(holder) != "${h}" ]] || gh api -X DELETE "${lock_refs}/tags/binhost-lock" || true
		continue
	fi
	msg "waiting for the publisher of run ${run:-?}"
	sleep 60
done
((locked)) || die "the binhost lock is still held (tag binhost-lock)"

for s in "${shards[@]}"; do
	mkdir -p "${work}/remote/${s}"
	# A shard that does not exist yet (404) is empty; any other error would lose its index.
	code=$(curl -sSL --retry 5 --retry-all-errors -w '%{http_code}' -o "${work}/remote/${s}/Packages" \
		"https://github.com/${repo}/releases/download/${s}/Packages") || die "cannot read the index of ${s}"
	case ${code} in
		200) ;;
		404) # empty, unless a publisher died while it swapped the index (below)
			curl -fsSL --retry 5 -o "${work}/remote/${s}/Packages" \
				"https://github.com/${repo}/releases/download/${s}/Packages.new" 2>/dev/null ||
				rm -f "${work}/remote/${s}/Packages" ;;
		*) die "HTTP ${code} for the index of ${s}" ;;
	esac
done
python3 "${top}/tools/binhost_shards.py" ${KEEP_PUBLISHED:+--keep-published} "${pkgdir}" "${work}/remote" "${work}/out" "${shards[@]}"

declare -A rid
for s in "${shards[@]}"; do
	gh release view "${s}" -R "${repo}" >/dev/null 2>&1 ||
		gh release create "${s}" -R "${repo}" --title "Binary packages (binhost, ${s})" --latest=false \
			--notes "Part of the yoiCore-linux binhost: Portage and yoi fetch Packages and the binpkgs listed in it (config/client/etc/portage/binrepos.conf)."
	quota
	rid[${s}]=$(gh api "repos/${repo}/releases/tags/${s}" --jq .id)
	# Upload what is new or differs: a rebuild can reuse a binpkg name with other bytes.
	gh api --paginate "repos/${repo}/releases/${rid[${s}]}/assets?per_page=100" \
		--jq '.[] | "\(.id) \(.state) \(.name) \(.digest // "")"' > "${work}/${s}.assets"
	# An upload cut short leaves an asset that gh does not see but that keeps its name taken.
	while read -r id; do
		retry gh api -X DELETE "repos/${repo}/releases/assets/${id}"
	done < <(awk '$2 != "uploaded" {print $1}' "${work}/${s}.assets")
	awk '$2 == "uploaded" {print $3, $4}' "${work}/${s}.assets" | sort > "${work}/${s}.have"
	# Files that neither the current nor the new index lists (a publisher died
	# before its index) take room that binhost_shards.py does not count.
	while read -r f; do
		retry gh release delete-asset "${s}" "${f}" -R "${repo}" --yes
	done < <(cut -d' ' -f1 "${work}/${s}.have" | grep -vxE 'Packages(\.new)?' |
		grep -vxFf <(cat "${work}/remote/${s}/Packages" "${work}/out/${s}/Packages" 2>/dev/null | sed -n 's/^PATH: //p'))
	new=()
	while read -r f; do
		grep -qxF "${f} sha256:$(sha256sum "${work}/out/${s}/${f}" | cut -d' ' -f1)" "${work}/${s}.have" ||
			new+=("${work}/out/${s}/${f}")
	done < <(find "${work}/out/${s}" -name '*.gpkg.tar' -printf '%f\n' | sort)
	msg "${s}: ${#new[@]} binpkgs to upload"
	for ((i = 0; i < ${#new[@]}; i += 20)); do
		retry gh release upload "${s}" -R "${repo}" --clobber "${new[@]:i:20}"
	done
done
# --clobber deletes an asset before it uploads the new one, and a client that
# comes in between finds no package: upload beside it, then delete and rename.
same_index() { cmp -s <(grep -v '^TIMESTAMP: ' "$1") <(grep -v '^TIMESTAMP: ' "$2"); }
asset_id() { gh api --paginate "repos/${repo}/releases/${rid[$1]}/assets?per_page=100" --jq ".[] | select(.name == \"$2\") | .id"; }
swap_index() {
	local old new
	new=$(asset_id "$1" Packages.new) && old=$(asset_id "$1" Packages) || return 1
	[[ -n ${new} ]] || { [[ -n ${old} ]]; return; } # renamed by an attempt that lost its answer
	[[ -z ${old} ]] || gh api -X DELETE "repos/${repo}/releases/assets/${old}" || return 1
	gh api -X PATCH "repos/${repo}/releases/assets/${new}" -f name=Packages >/dev/null
}
for s in "${shards[@]}"; do
	if [[ -f ${work}/remote/${s}/Packages ]] && awk '$1 == "Packages" {f = 1} END {exit !f}' "${work}/${s}.have" &&
		same_index "${work}/remote/${s}/Packages" "${work}/out/${s}/Packages"; then
		continue
	fi
	cp "${work}/out/${s}/Packages" "${work}/Packages.new"
	retry gh release upload "${s}" -R "${repo}" --clobber "${work}/Packages.new"
	retry swap_index "${s}"
done
# Delete what the new index does not list any more: the replaced binpkgs.
for s in "${shards[@]}"; do
	{ echo Packages; echo Packages.new; sed -n 's/^PATH: //p' "${work}/out/${s}/Packages"; } | sort > "${work}/${s}.keep"
	while read -r f; do
		retry gh release delete-asset "${s}" "${f}" -R "${repo}" --yes ||
			msg "left behind: ${s}/${f}" # harmless: the index does not list it
	done < <(cut -d' ' -f1 "${work}/${s}.have" | sort | comm -23 - "${work}/${s}.keep")
done
msg "binhost: https://github.com/${repo}/releases/tag/${shards[0]} (+$((${#shards[@]} - 1)) shards)"
