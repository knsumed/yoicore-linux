#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# One step of the bootstrap on a GitHub-hosted runner (architecture C36,
# .github/workflows/bootstrap*.yml).  A runner job lasts at most 6 h, so the
# bootstrap (LFS stage0, then stage0 -> stage3) runs as a chain of steps: each
# step builds for a fixed time budget, stops the build, and packs $LFS into a
# checkpoint that the next step unpacks.  The bootstrap scripts are resumable
# (stamps in $LFS/.yoicore/stamps), so a stopped build simply continues.
#
# The runner is a throwaway VM: the build runs directly on it, as root.
#
# Usage (root):
#   tests/ci/bootstrap-step.sh prepare            free disk, seed tools, swap, Portage checkout
#   tests/ci/bootstrap-step.sh portage            only the Portage checkout, in $PORTAGE_SRC
#   tests/ci/bootstrap-step.sh unpack CKPT_DIR    restore $LFS from a checkpoint
#   tests/ci/bootstrap-step.sh build MINUTES      build; prints state=done|continue|failed
#   tests/ci/bootstrap-step.sh pack CKPT_DIR      write the checkpoint
set -euo pipefail

top=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
export LFS=${LFS:-/mnt/lfs}
export PORTAGE_SRC=${PORTAGE_SRC:-/opt/portage-src}
export YOI_LOGS=${YOI_LOGS:-${top}/work/ci/logs}
PORTAGE_TAG=portage-3.0.84
# Seed host tools (check-host.sh header); the runner is Ubuntu.
SEED_TOOLS=(build-essential bison gawk m4 texinfo python3 xz-utils zstd wget curl rsync patch perl)

log() { printf '[ci] %s\n' "$*" >&2; }

# Runner network hiccups happen: try a command 5 times, 30 s apart.
retry() {
	local i
	for i in 1 2 3 4 5; do
		"$@" && return 0
		log "attempt ${i} failed: $*"
		sleep 30
	done
	return 1
}

# Host-side Portage (fetch-distfiles, publish-recipes): the release tarball from
# Gentoo, checked against the SHA512 that stage0-to-stage3.sh also uses.
portage_src() {
	[[ ! -f ${PORTAGE_SRC}/bin/emerge ]] || return 0
	local sha tb=/tmp/portage-src.tar.bz2
	sha=$(sed -n 's/^PORTAGE_SHA512=//p' "${top}/bootstrap/stage0-to-stage3.sh")
	# shellcheck disable=SC2016  # expanded by the child shell
	retry bash -c 'source "$1/bootstrap/lib.sh" && fetch_first "$2" "$(gentoo_mirror_url "$3")"' \
		_ "${top}" "${tb}" "${PORTAGE_TAG}.tar.bz2"
	echo "${sha}  ${tb}" | sha512sum --check --quiet
	mkdir -p "${PORTAGE_SRC}"
	tar -xjf "${tb}" -C "${PORTAGE_SRC}" --strip-components=1
}

prepare() {
	log "disk before cleanup: $(df -h --output=avail / | tail -1)"
	# Preinstalled SDKs the bootstrap does not use.
	rm -rf /usr/share/dotnet /usr/local/lib/android /opt/ghc /usr/local/.ghcup \
		/opt/hostedtoolcache /usr/local/share/boost /usr/share/swift /usr/local/share/powershell \
		/usr/local/share/chromium /usr/local/lib/node_modules /opt/microsoft /opt/google
	docker system prune -af >/dev/null 2>&1 || true
	log "disk after cleanup: $(df -h --output=avail / | tail -1)"

	export DEBIAN_FRONTEND=noninteractive
	retry apt-get -qq update
	apt-get -qq install -y "${SEED_TOOLS[@]}" >/dev/null
	ln -sf bash /bin/sh   # LFS chapter 2: /bin/sh must be bash

	# 7 GB RAM: add swap for the LLVM link steps.
	if ! swapon --show=NAME --noheadings | grep -q /swap-ci; then
		fallocate -l 6G /swap-ci && chmod 600 /swap-ci && mkswap -q /swap-ci && swapon /swap-ci
	fi

	portage_src
	mkdir -p "${LFS}" "${YOI_LOGS}"
	nproc; free -g; df -h /
}

unmount_lfs() {
	local m
	while read -r m; do
		umount -l "${m}" 2>/dev/null || true
	done < <(findmnt -R -n -l -o TARGET "${LFS}" 2>/dev/null | grep -vx "${LFS}" | sort -r)
	while read -r m; do
		umount -l "${m}" 2>/dev/null || true
	done < <(findmnt -n -l -o TARGET | grep "^${LFS}/" | sort -r)
}

unpack() {
	local dir=$1
	[[ -f ${dir}/lfs.tar.zst ]] || { log "no checkpoint in ${dir}: starting from scratch"; return 0; }
	log "unpacking checkpoint ($(du -h "${dir}/lfs.tar.zst" | cut -f1))"
	mkdir -p "${LFS}"
	zstd -dc "${dir}/lfs.tar.zst" | tar -x --numeric-owner --xattrs --xattrs-include='*' \
		--acls -p -C "${LFS}"
	rm -f "${dir}/lfs.tar.zst"
	# The lfs user only matters before stage0 is complete (chapter 7 hands
	# everything to root); recreate it with the same ids as before.
	if [[ -f ${LFS}/.yoicore/lfs-ids ]]; then
		local uid gid
		read -r uid gid < "${LFS}/.yoicore/lfs-ids"
		getent group lfs >/dev/null || groupadd -g "${gid}" lfs
		getent passwd lfs >/dev/null || useradd -s /bin/bash -u "${uid}" -g lfs -m -k /dev/null lfs
	fi
	log "stamps: $(find "${LFS}/.yoicore/stamps" -type f -printf '%f ' 2>/dev/null)"
}

pack() {
	local dir=$1
	unmount_lfs
	mkdir -p "${dir}" "${LFS}/.yoicore"
	if getent passwd lfs >/dev/null; then
		echo "$(id -u lfs) $(id -g lfs)" > "${LFS}/.yoicore/lfs-ids"
	fi
	log "packing checkpoint"
	tar -c --numeric-owner --xattrs --xattrs-include='*' --acls -C "${LFS}" \
		--exclude=./var/tmp/portage --exclude=./var/tmp/stage3/var/tmp/portage \
		--exclude=./tmp/* . | zstd -T0 -3 -q -o "${dir}/lfs.tar.zst"
	chmod 644 "${dir}/lfs.tar.zst"
	log "checkpoint: $(du -h "${dir}/lfs.tar.zst" | cut -f1)"
}

stage3_tarball() { find "${top}/work/stage3" -name 'stage3-yoicore-*.tar.zst' 2>/dev/null | head -1; }

build() {
	local minutes=$1 pid rc=0 waited=0
	mkdir -p "${YOI_LOGS}" "${LFS}/var/tmp"
	PORTAGE_TMPDIR="${LFS}/var/tmp" "${top}/pipeline/measure.sh" "${YOI_LOGS}/measure.csv" 30 &
	local mpid=$!

	if [[ ! -f ${LFS}/.yoicore/stamps/stage0 ]]; then
		"${top}/bootstrap/check-host.sh" > "${YOI_LOGS}/check-host.log" 2>&1 ||
			{ cat "${YOI_LOGS}/check-host.log" >&2; kill "${mpid}" 2>/dev/null || true
			  echo "state=failed"; return 0; }
	fi
	# shellcheck disable=SC2016  # $1 expands in the child shell
	# Own session, so the whole build (chroot, emerge, make) can be stopped.
	setsid bash -c '"$1/bootstrap/build-stage0.sh" && OUT="$1/work/stage3" "$1/bootstrap/stage0-to-stage3.sh"' \
		_ "${top}" > "${YOI_LOGS}/bootstrap.log" 2>&1 &
	pid=$!
	while kill -0 "${pid}" 2>/dev/null && (( waited < minutes * 60 )); do
		sleep 30; waited=$((waited + 30))
	done
	if kill -0 "${pid}" 2>/dev/null; then
		log "time budget (${minutes} min) reached: stopping the build"
		kill -TERM -- "-${pid}" 2>/dev/null || true
		for _ in $(seq 24); do kill -0 "${pid}" 2>/dev/null || break; sleep 5; done
		kill -KILL -- "-${pid}" 2>/dev/null || true
		wait "${pid}" 2>/dev/null || true
		rc=124
	else
		wait "${pid}" || rc=$?
	fi
	kill "${mpid}" 2>/dev/null || true
	unmount_lfs
	tail -n 30 "${YOI_LOGS}/bootstrap.log" >&2
	if [[ -n $(stage3_tarball) ]]; then
		echo "state=done"
	elif (( rc == 124 )); then
		echo "state=continue"
	else
		log "build failed (rc=${rc})"
		echo "state=failed"
	fi
}

case ${1:-} in
	prepare) prepare ;;
	portage) portage_src ;;
	unpack) unpack "${2:?checkpoint dir}" ;;
	pack) pack "${2:?checkpoint dir}" ;;
	build) build "${2:?minutes}" ;;
	*) sed -n '4,19p' "$0"; exit 1 ;;
esac
