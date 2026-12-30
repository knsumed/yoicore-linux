#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Merge a PKGDIR into the binhost: releases "packages", "packages-2", ... of
# the public repository (architecture C54), the shards that
# config/client/etc/portage/binrepos.conf lists.  tools/binhost_shards.py
# decides what goes where; this script talks to GitHub.  Order: every new
# binpkg first, then the indexes, then deletion of replaced binpkgs, so an
# index never lists a missing file.  With the maintainer's subkeys each index
# gets a signature, Packages.asc, by S-pkg (C75); without them there is none.
#
# Usage: pipeline/publish-binhost.sh PKGDIR
# Environment: GH_TOKEN (Contents: write), RELEASES_REPO (default knsumed/yoicore-linux),
#   KEEP_PUBLISHED=1 (equivalent builds do not replace published ones),
#   YOI_SUBKEYS and YOI_KEY_PASSPHRASE (docs/signing.md; empty: no signature)
# Publishers run one at a time: the tag "binhost-lock" is the lock.
# Check: tools/tests/test_publish_binhost.py, test_binhost_shards.py; after a run, each shard's
#        Packages lists only assets of that release.
set -euo pipefail
# Kept from every program started here; only sign_indexes uses them.
export -n YOI_SUBKEYS YOI_KEY_PASSPHRASE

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

# --- signature of the indexes (C75) ---
# signed_right DIR: DIR/Packages.asc is a signature of DIR/Packages by the published key.
signed_right() {
	[[ -s $1/Packages.asc && -s ${work}/public.gpg ]] &&
		gpgv --quiet --keyring "${work}/public.gpg" "$1/Packages.asc" "$1/Packages" 2>/dev/null
}
# In a subshell of its own: the keyring lives in memory (/dev/shm), for the
# seconds that signing takes.
sign_indexes() (
	umask 077
	GNUPGHOME=$(mktemp -d /dev/shm/yoi-sign.XXXXXX)
	export GNUPGHOME
	trap 'gpgconf --kill gpg-agent || true; rm -rf "${GNUPGHOME}"' EXIT
	printf '%s\n' "${YOI_SUBKEYS}" > "${GNUPGHOME}/subkeys"
	printf '%s' "${YOI_KEY_PASSPHRASE:-}" > "${GNUPGHOME}/passphrase"
	fpr=$("${top}/pipeline/keys/ci-unlock.sh" "${GNUPGHOME}/subkeys" "${GNUPGHOME}/passphrase" | sed -n 's/^S-pkg //p')
	rm "${GNUPGHOME}/subkeys" "${GNUPGHOME}/passphrase"
	[[ -n ${fpr} ]] || die "no S-pkg among the subkeys"
	for s in "${shards[@]}"; do
		gpg --batch --quiet --pinentry-mode error --local-user "${fpr}!" --armor --detach-sign \
			--output "${work}/out/${s}/Packages.asc" "${work}/out/${s}/Packages"
		signed_right "${work}/out/${s}" || die "the signature of ${s} does not match the published key"
	done
)

mapfile -t shards < <(sed -n 's|^sync-uri = .*/releases/download/||p' \
	"${top}/config/client/etc/portage/binrepos.conf/yoicore.conf")
((${#shards[@]})) || die "no shard in binrepos.conf"

work=$(mktemp -d)
trap 'rm -rf "${work}"' EXIT
public=$(find "${top}/repo/yoicore/sec-keys/openpgp-keys-yoicore/files" -name '*.asc' 2>/dev/null | sort | tail -1)
[[ -z ${public} ]] || gpg --batch --quiet --dearmor < "${public}" > "${work}/public.gpg"

# --- lock: the ref below exists while a publisher works; it names its run ---
# Over git, not the API: after many uploads GitHub refuses to create anything
# there for half an hour, and no publisher could start.  A push with a lease
# creates or deletes the ref only if it still is what this script saw.  The ref
# points at a blob: a commit with older workflows would need more rights.
remote=https://github.com/${repo}
lock=refs/tags/binhost-lock
lock_sha=$(printf '%s %s\n%s %s\n' "${GITHUB_RUN_ID:-local}" "${GITHUB_JOB:-}" "${EPOCHSECONDS}" "${RANDOM}" |
	git -C "${top}" hash-object -w --stdin)
holder() { git ls-remote "${remote}" "${lock}" 2>/dev/null | cut -f1; } # empty: no lock
move_lock() { # FROM TO (empty: no ref)
	# The checkout holds no token: gh hands GH_TOKEN to this push alone.
	git -C "${top}" -c credential.helper= -c 'credential.helper=!gh auth git-credential' \
		push -q --force-with-lease="${lock}:$1" "${remote}" "$2:${lock}" 2>"${work}/push.err"
}
unlock() {
	local n
	for n in 1 2 3 4 5; do
		! move_lock "${lock_sha}" "" || break
		[[ $(holder) == "${lock_sha}" ]] || break
		sleep $((n * 10))
	done
	rm -rf "${work}"
}
# "RUN JOB" of the lock SHA; until 2026-12-24 locks were tag objects.
owner() {
	git -C "${top}" fetch -q --depth=1 "${remote}" "${lock}" 2>/dev/null || return 0
	git -C "${top}" cat-file blob "$1" 2>/dev/null | head -1 ||
		git -C "${top}" cat-file tag "$1" 2>/dev/null | sed '1,/^$/d' | head -1 || true
}
# over "RUN JOB": that job has ended.  A run goes on after a job that was killed
# (publish-again of binpkgs.yml), and may wait for a runner behind those that
# wait for this lock.  The jobs of a matrix share one name: all must have ended.
over() {
	local id=${1%% *} job=${1#* }
	[[ ${id} =~ ^[0-9]+$ ]] || return 1
	[[ $(gh api "repos/${repo}/actions/runs/${id}" --jq .status 2>/dev/null) == completed ||
		$(gh api "repos/${repo}/actions/runs/${id}/jobs?per_page=100" 2>/dev/null |
			jq --arg job "${job}" '[.jobs[] | select(.name == $job or (.name | startswith($job + " ("))) | .status] | length > 0 and all(. == "completed")') == true ]]
}
locked=0 free=0
for ((i = 0; i < 900; i++)); do # five hours: the jobs that call this end after 350 minutes
	if move_lock "" "${lock_sha}"; then
		locked=1
		trap unlock EXIT
		break
	fi
	if ((i % 30 == 0)); then # `over` costs API quota
		h=$(holder)
		run=$([[ -z ${h} ]] || owner "${h}")
		if over "${run}"; then
			msg "removing the lock of finished run ${run}"
			move_lock "${h}" "" || true
			continue
		fi
		if [[ -z ${h} ]]; then # nobody holds it: the push itself fails
			msg "cannot take the lock: $(cat "${work}/push.err")"
			((++free < 4)) || die "nobody holds the binhost lock, but this job cannot take it"
		else
			free=0
			msg "waiting for the publisher of run ${run:-?}"
		fi
	fi
	sleep 20
done
((locked)) || die "the binhost lock is still held (tag binhost-lock)"

create() {
	gh release view "$1" -R "${repo}" >/dev/null 2>&1 ||
		gh release create "$1" -R "${repo}" --title "Binary packages (binhost, $1)" --latest=false \
			--notes "Part of the yoiCore-linux binhost: Portage and yoi fetch Packages and the binpkgs listed in it (config/client/etc/portage/binrepos.conf)."
}
# One call per release: with it come its assets, all of them.  Listing the
# assets takes ten, and 28 releases used up most of the hourly quota.
load() {
	quota
	assets_of "$1" 2>/dev/null || { create "$1" && assets_of "$1"; }
}
assets_of() {
	gh api "repos/${repo}/releases/tags/$1" \
		--jq '.assets[] | "\(.id) \(.state) \(.name) \(.digest // "")"' > "${work}/$1.assets"
}
# fetch SHARD ASSET FILE: that asset as the release has it now, or status 1 if it
# has none.  The download address can give the version before for some minutes:
# a publisher that took it for the index of now deleted the files of the one
# before it (30 December).  The API gives an asset by its number.
fetch() {
	local n id digest
	read -r id digest < <(awk -v n="$2" '$3 == n && $2 == "uploaded" {print $1, $4}' "${work}/$1.assets") || return 1
	for ((n = 0; n < 5; n++)); do
		if ((n == 0)); then
			curl -fsSL --retry 5 -o "$3" "https://github.com/${repo}/releases/download/$1/$2" 2>/dev/null || true
		else
			quota
			gh api -H 'Accept: application/octet-stream' "repos/${repo}/releases/assets/${id}" > "$3" || sleep $((n * 10))
		fi
		[[ ! -f $3 || ${digest} != "sha256:$(sha256sum < "$3" | cut -d' ' -f1)" ]] || return 0
	done
	die "cannot read $2 of $1 as it is now"
}
for s in "${shards[@]}"; do
	mkdir -p "${work}/remote/${s}"
	index=${work}/remote/${s}/Packages
	retry load "${s}"
	# A shard without an index is empty, unless a publisher died while it swapped it (below).
	fetch "${s}" Packages "${index}" || fetch "${s}" Packages.new "${index}" || continue
	fetch "${s}" Packages.asc "${index}.asc" || true
	# What the index lists and the release does not have can be published again.
	sed -n 's/^PATH: //p' "${index}" |
		grep -vxFf <(awk '$2 == "uploaded" {print $3}' "${work}/${s}.assets") > "${work}/${s}.missing" || continue
	(($(wc -l < "${work}/${s}.missing") <= 50)) || die "too many files of ${s} are missing: nothing changed"
	msg "${s}: the index lists files that are not there: $(tr '\n' ' ' < "${work}/${s}.missing")"
	awk -v RS= -v ORS='\n\n' -v FS='\n' 'NR == FNR {for (i = 1; i <= NF; i++) gone[$i]; next}
		{for (i = 1; i <= NF; i++) if ($i ~ /^PATH: / && substr($i, 7) in gone) next; print}' \
		"${work}/${s}.missing" "${index}" > "${work}/index"
	mv "${work}/index" "${index}"
done
# The recipes of now, not those this job was started with.
git -C "${top}" fetch -q --depth=1 "${remote}" main || die "cannot read the main branch"
git -C "${top}" ls-tree -r --name-only FETCH_HEAD repo/yoicore/ |
	sed -n 's|^repo/yoicore/\([^/]*\)/[^/]*/\([^/]*\)\.ebuild$|\1/\2|p' > "${work}/current"
python3 "${top}/tools/binhost_shards.py" --current="${work}/current" ${KEEP_PUBLISHED:+--keep-published} "${pkgdir}" "${work}/remote" "${work}/out" "${shards[@]}"
signed=()
if [[ -n ${YOI_SUBKEYS:-} ]]; then
	sign_indexes
	signed=(Packages.asc)
	msg "indexes signed"
fi
unset YOI_SUBKEYS YOI_KEY_PASSPHRASE

# drop NAME ID: delete an asset.  One that is gone already (404) is no failure:
# five attempts for each once blocked the lock for an hour.
drop() {
	local answer
	answer=$(gh api -X DELETE "repos/${repo}/releases/assets/$2" 2>&1) || [[ ${answer} == *"HTTP 404"* ]] || {
		printf '%s\n' "${answer}" >&2
		return 1
	}
}
# An upload cut short leaves an asset that only the full list shows but that
# keeps its name taken: look for those when an upload fails.
upload() {
	local shard=$1 id
	shift
	gh release upload "${shard}" -R "${repo}" --clobber "$@" && return
	while read -r id; do
		gh api -X DELETE "repos/${repo}/releases/assets/${id}" </dev/null || true
	done < <(gh api --paginate "repos/${repo}/releases/$(gh api "repos/${repo}/releases/tags/${shard}" --jq .id)/assets?per_page=100" \
		--jq '.[] | select(.state != "uploaded") | .id')
	return 1
}
for s in "${shards[@]}"; do
	# Upload what is new or differs: a rebuild can reuse a binpkg name with other bytes.
	awk '$2 == "uploaded" {print $3, $4}' "${work}/${s}.assets" | sort > "${work}/${s}.have"
	# Files that neither the current nor the new index lists (a publisher died
	# before its index) take room that binhost_shards.py does not count.
	while read -r f; do
		retry drop "${s}/${f}" "$(awk -v f="${f}" '$3 == f {print $1}' "${work}/${s}.assets")"
	done < <(cut -d' ' -f1 "${work}/${s}.have" | grep -vxE 'Packages(\.asc)?(\.new)?|Packages\.(sums|tar\.zst)' |
		grep -vxFf <(cat "${work}/remote/${s}/Packages" "${work}/out/${s}/Packages" 2>/dev/null | sed -n 's/^PATH: //p'))
	new=()
	while read -r f; do
		grep -qxF "${f} sha256:$(sha256sum "${work}/out/${s}/${f}" | cut -d' ' -f1)" "${work}/${s}.have" ||
			new+=("${work}/out/${s}/${f}")
	done < <(find "${work}/out/${s}" -name '*.gpkg.tar' -printf '%f\n' | sort)
	msg "${s}: ${#new[@]} binpkgs to upload"
	for ((i = 0; i < ${#new[@]}; i += 20)); do
		retry upload "${s}" "${new[@]:i:20}"
	done
done
# --clobber deletes an asset before it uploads the new one, and a client that
# comes in between finds no package: upload beside it, then delete and rename.
same_index() { cmp -s <(grep -v '^TIMESTAMP: ' "$1") <(grep -v '^TIMESTAMP: ' "$2"); }
# The signature follows at once.  Between the two, yoi 2 finds the right one
# under its .new name.
swap_index() {
	local assets=repos/${repo}/releases/assets list name old new
	list=$(gh api "repos/${repo}/releases/tags/$1" --jq '.assets[] | "\(.name) \(.id)"') || return 1
	for name in Packages "${signed[@]}"; do
		new=$(sed -n "s/^${name}\.new //p" <<< "${list}") old=$(sed -n "s/^${name} //p" <<< "${list}")
		if [[ -z ${new} ]]; then
			[[ -n ${old} ]] || return 1
			continue # renamed by an attempt that lost its answer
		fi
		[[ -z ${old} ]] || gh api -X DELETE "${assets}/${old}" || return 1
		gh api -X PATCH "${assets}/${new}" -f name="${name}" >/dev/null || return 1
	done
	((${#signed[@]})) && return
	while read -r old; do # the signature of the old index
		gh api -X DELETE "${assets}/${old}" </dev/null || return 1
	done < <(sed -n 's/^Packages\.asc\(\.new\)\? //p' <<< "${list}")
}
# Packages.sums in the first release: the SHA256 of every index, so that one
# request tells yoi 2 which ones changed.  No sums while they are replaced, nor
# after a publisher that died there: clients then ask every release.
# Packages.tar.zst beside it: all indexes and signatures in one download (C85).
# yoi 2 takes from it only the indexes that Packages.sums names.
sums() {
	local files=("${work}/Packages.sums")
	[[ ! -f ${work}/Packages.tar.zst ]] || files=("${work}/Packages.tar.zst" "${files[@]}")
	retry upload "${shards[0]}" "${files[@]}"
}
replaced=0
for s in "${shards[@]}"; do
	if [[ -f ${work}/remote/${s}/Packages && ! -s ${work}/${s}.missing ]] && awk '$1 == "Packages" {f = 1} END {exit !f}' "${work}/${s}.have" &&
		same_index "${work}/remote/${s}/Packages" "${work}/out/${s}/Packages"; then
		# An index and its signature are always replaced together: a client whose
		# index did not change need not ask for the signature.
		if signed_right "${work}/remote/${s}" ||
			[[ ! -f ${work}/remote/${s}/Packages.asc && ${#signed[@]} == 0 ]]; then
			cp "${work}/remote/${s}/Packages"* "${work}/out/${s}/"
			continue
		fi
	fi
	if ((!replaced)); then
		echo "being replaced" > "${work}/Packages.sums"
		sums
		replaced=1
	fi
	new=()
	for f in Packages "${signed[@]}"; do
		cp "${work}/out/${s}/${f}" "${work}/${f}.new"
		new+=("${work}/${f}.new")
	done
	retry upload "${s}" "${new[@]}"
	retry swap_index "${s}"
done
(cd "${work}/out" && sha256sum "${shards[@]/%//Packages}" | sed 's|/Packages$||') > "${work}/Packages.sums"
if ((replaced)) || ! grep -q '^Packages\.tar\.zst ' "${work}/${shards[0]}.have" ||
	! grep -qxF "Packages.sums sha256:$(sha256sum "${work}/Packages.sums" | cut -d' ' -f1)" "${work}/${shards[0]}.have"; then
	(cd "${work}/out" && tar -c --owner=0 --group=0 --numeric-owner -- */Packages*) |
		zstd -q -19 -T0 -o "${work}/Packages.tar.zst" || {
		msg "no Packages.tar.zst: clients ask every release"
		rm -f "${work}/Packages.tar.zst"
	}
	sums
fi
# renew SHARD: delete the release and create it with the files of its new index.
# For some seconds clients do not find it; the index comes last.
renew() {
	local f n files=()
	while read -r f; do
		[[ -e ${work}/out/$1/${f} ]] ||
			curl -fsSL --retry 5 -o "${work}/out/$1/${f}" "https://github.com/${repo}/releases/download/$1/${f}" ||
			die "cannot fetch $1/${f}: nothing deleted"
		files+=("${work}/out/$1/${f}")
	done < <(sed -n 's/^PATH: //p' "${work}/out/$1/Packages")
	msg "$1: made anew with ${#files[@]} binpkgs"
	retry gh release delete "$1" -R "${repo}" --yes --cleanup-tag
	for ((n = 0; n < 10; n++)); do # GitHub may still show the old one
		gh release view "$1" -R "${repo}" >/dev/null 2>&1 || break
		sleep 5
	done
	retry create "$1"
	((!${#files[@]})) || retry upload "$1" "${files[@]}"
	files=("${work}/out/$1/Packages")
	[[ ! -f ${work}/out/$1/Packages.asc ]] || files+=("${work}/out/$1/Packages.asc")
	retry upload "$1" "${files[@]}"
	[[ $1 != "${shards[0]}" ]] || sums
}
# Delete what the new index does not list any more: the replaced binpkgs.
for s in "${shards[@]}"; do
	{ printf '%s\n' Packages{,.asc}{,.new} Packages.{sums,tar.zst}; sed -n 's/^PATH: //p' "${work}/out/${s}/Packages"; } | sort > "${work}/${s}.keep"
	cut -d' ' -f1 "${work}/${s}.have" | sort | comm -23 - "${work}/${s}.keep" > "${work}/${s}.drop"
	# Each deletion costs quota (1000 calls an hour).  When nearly all goes
	# (sign-binhost.yml moves whole releases), make the release anew instead.
	if (($(wc -l < "${work}/${s}.drop") > 100)) && (($(grep -c '^PATH: ' "${work}/out/${s}/Packages" || true) <= 50)); then
		renew "${s}"
		continue
	fi
	while read -r f; do
		retry drop "${s}/${f}" "$(awk -v f="${f}" '$3 == f {print $1}' "${work}/${s}.assets")" ||
			msg "left behind: ${s}/${f}" # harmless: the index does not list it
	done < "${work}/${s}.drop"
done
msg "binhost: https://github.com/${repo}/releases/tag/${shards[0]} (+$((${#shards[@]} - 1)) shards)"
