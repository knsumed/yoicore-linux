#!/usr/bin/env bash
# shellcheck disable=SC2034  # this library defines variables for the scripts that source it
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Shared helpers for the bootstrap scripts.  Source this file.

: "${LFS_VERSION:=12.4}"
: "${LFS:=/mnt/lfs}"
: "${LFS_TGT:=$(uname -m)-lfs-linux-gnu}"
: "${YOI_JOBS:=$(nproc)}"

YOI_TOP=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
YOI_LFS_DIR="${YOI_TOP}/bootstrap/lfs/${LFS_VERSION}"
YOI_STAMPS="${LFS}/.yoicore/stamps"
YOI_LOGS="${YOI_LOGS:-${YOI_TOP}/bootstrap/logs}"

msg()  { printf '\033[1;32m>>>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!!\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m!!!\033[0m %s\n' "$*" >&2; exit 1; }

# Downloads: wget when present, else curl (a yoiCore host has curl in
# @system; wget is not packaged).  Both resume partial files.
fetch_url() { # url out
	if command -v wget >/dev/null; then
		wget --continue --no-verbose -O "$2" "$1"
	else
		curl -fL --retry 3 --continue-at - --silent --show-error -o "$2" "$1"
	fi
}
# URL of FILE on Gentoo's distfiles mirror (layout.conf: filename-hash
# BLAKE2B 8, i.e. a directory named after the first two hex digits).
gentoo_mirror_url() { # file
	local h
	h=$(python3 -c 'import hashlib, sys; print(hashlib.blake2b(sys.argv[1].encode()).hexdigest()[:2])' "$1")
	echo "https://distfiles.gentoo.org/distfiles/${h}/$1"
}
fetch_first() { # out url...   (first URL that works)
	local out=$1 url
	shift
	for url in "$@"; do
		fetch_url "${url}" "${out}" && return 0
		rm -f "${out}"
	done
	return 1
}
fetch_list() { # list-file dir   (one URL per line, as the LFS wget-list)
	local url
	while read -r url; do
		[[ -n ${url} && ${url} != \#* ]] || continue
		fetch_url "${url}" "$2/${url##*/}"
	done <"$1"
}

require_root() {
	[[ ${EUID} -eq 0 ]] || die "this step must run as root"
}

stamp_done() { [[ -f "${YOI_STAMPS}/$1.done" ]]; }
stamp_set()  { mkdir -p "${YOI_STAMPS}"; date -u +%FT%TZ > "${YOI_STAMPS}/$1.done"; }

# Top-level directory of a source archive (first path component).
tarball_dir() {
	tar -tf "$1" | head -n1 | cut -d/ -f1
}

# Run "$@" with its output appended to a per-step log; keep the exit status.
logged() {
	local name=$1; shift
	mkdir -p "${YOI_LOGS}"
	local log="${YOI_LOGS}/${name}.log"
	local start end rc
	start=$(date +%s)
	set +e
	"$@" >>"${log}" 2>&1
	rc=$?
	set -e
	end=$(date +%s)
	printf '%s\t%s\t%ss\trc=%s\n' "$(date -u +%FT%TZ)" "${name}" "$((end - start))" "${rc}" \
		>> "${YOI_LOGS}/timings.tsv"
	if [[ ${rc} -ne 0 ]]; then
		warn "${name} failed (rc=${rc}); last lines of ${log}:"
		tail -n 30 "${log}" >&2
	fi
	return "${rc}"
}

# The LFS user's environment (LFS book, section 4.4), passed explicitly with
# `env -i` instead of writing ~lfs/.bashrc and touching the host's bash setup.
lfs_env() {
	local path=/usr/bin
	[[ -L /bin ]] || path=/bin:${path}
	echo "HOME=/home/lfs TERM=${TERM:-linux} LFS=${LFS} LC_ALL=POSIX LFS_TGT=${LFS_TGT}" \
		"PATH=${LFS}/tools/bin:${path} CONFIG_SITE=${LFS}/usr/share/config.site" \
		"MAKEFLAGS=-j${YOI_JOBS}"
}

# Mount the virtual kernel file systems under a root (default: $LFS).
mount_kernfs() {
	local r=${1:-${LFS}}
	mkdir -p "${r}"/{dev,proc,sys,run}
	mountpoint -q "${r}/dev"  || mount --bind /dev "${r}/dev"
	mountpoint -q "${r}/dev/pts" || mount -t devpts devpts -o gid=5,mode=0620 "${r}/dev/pts"
	mountpoint -q "${r}/proc" || mount -t proc proc "${r}/proc"
	mountpoint -q "${r}/sys"  || mount -t sysfs sysfs "${r}/sys"
	mountpoint -q "${r}/run"  || mount -t tmpfs tmpfs "${r}/run"
	if [[ -h "${r}/dev/shm" ]]; then
		install -d -m 1777 "${r}$(realpath /dev/shm)"
	else
		mountpoint -q "${r}/dev/shm" || mount -t tmpfs -o nosuid,nodev tmpfs "${r}/dev/shm"
	fi
}

umount_kernfs() {
	local r=${1:-${LFS}} m
	for m in dev/shm dev/pts sys proc run dev; do
		if mountpoint -q "${r}/${m}"; then
			umount "${r}/${m}" || warn "could not unmount ${r}/${m}"
		fi
	done
}

# Run a command inside the chroot with the environment of LFS section 7.4.
# CHROOT_DIR selects another root (default: $LFS).
in_chroot() {
	chroot "${CHROOT_DIR:-${LFS}}" /usr/bin/env -i HOME=/root TERM="${TERM:-linux}" \
		PATH=/usr/bin:/usr/sbin MAKEFLAGS="-j${YOI_JOBS}" TESTSUITEFLAGS="-j${YOI_JOBS}" \
		/bin/bash "$@"
}
