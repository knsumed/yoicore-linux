#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Build stage0: Linux From Scratch chapters 5-7 (plus the small stage0
# additions listed in bootstrap/lfs/<version>/order.tsv), unattended and
# resumable (roadmap J1.1, architecture §4).
#
# Usage (as root on the host):
#   LFS=/mnt/lfs bootstrap/build-stage0.sh            # all steps
#   LFS=/mnt/lfs bootstrap/build-stage0.sh --from 21  # resume from a step
#
# Every step leaves a stamp in $LFS/.yoicore/stamps; a step already stamped
# is skipped, so the script can be re-run after a failure.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

FROM=0
while [[ $# -gt 0 ]]; do
	case $1 in
		--from) FROM=$((10#$2)); shift 2 ;;
		-h|--help) sed -n '4,14p' "$0"; exit 0 ;;
		*) die "unknown argument: $1" ;;
	esac
done

require_root
[[ -d ${YOI_LFS_DIR} ]] || die "no extracted LFS scripts in ${YOI_LFS_DIR} (run bootstrap/lfs/extract_lfs.py)"
mkdir -p "${LFS}"

cleanup() { umount_kernfs; }
trap cleanup EXIT

# --- 1. sources -------------------------------------------------------------------
fetch_sources() {
	mkdir -p "${LFS}/sources"
	chmod a+wt "${LFS}/sources"
	fetch_list "${YOI_LFS_DIR}/wget-list-sysv" "${LFS}/sources" "${YOI_LFS_DIR}/md5sums" \
		"https://ftp.osuosl.org/pub/lfs/lfs-packages/${LFS_VERSION}"
	(cd "${LFS}/sources" && md5sum --check --quiet "${YOI_LFS_DIR}/md5sums")
}
if ! stamp_done sources; then
	msg "downloading and verifying LFS ${LFS_VERSION} sources"
	logged sources fetch_sources
	stamp_set sources
fi

# --- 2. LFS chapter 4: layout and the lfs user -------------------------------------
prepare_layout() {
	mkdir -p "${LFS}"/{etc,var} "${LFS}"/usr/{bin,lib,sbin} "${LFS}/tools"
	local i
	for i in bin lib sbin; do
		[[ -e "${LFS}/${i}" ]] || ln -s "usr/${i}" "${LFS}/${i}"
	done
	mkdir -p "${LFS}/lib64"
	getent group lfs >/dev/null || groupadd lfs
	getent passwd lfs >/dev/null || useradd -s /bin/bash -g lfs -m -k /dev/null lfs
	chown lfs "${LFS}"/{usr{,/*},var,etc,tools,lib64}
	chown lfs "${LFS}/sources"
}
if ! stamp_done layout; then
	msg "creating the LFS layout and the lfs user (LFS chapter 4)"
	logged layout prepare_layout
	stamp_set layout
fi

# --- 3. chapters 5-7 -------------------------------------------------------------------------
# Wrapper run for each package page: unpack, run the book's commands, clean up
# (LFS "General Compilation Instructions").
package_wrapper() { # $1 = sources dir, $2 = tarball, $3 = script
	cat <<-EOF
	set -e
	set +h
	umask 022
	cd "$1"
	dir=\$(tar -tf "$2" | head -n1 | cut -d/ -f1)
	rm -rf "\${dir}"
	tar -xf "$2"
	cd "\${dir}"
	source "$3"
	cd "$1"
	rm -rf "\${dir}"
	EOF
}

plain_wrapper() { # $1 = script
	printf 'set -e\nset +h\numask 022\nsource "%s"\n' "$1"
}

run_step() { # seq context script tarball
	local seq=$1 ctx=$2 script=$3 tarball=$4
	local name=${script%.sh}
	case ${ctx} in
		lfs)
			# Copy the book's commands where the lfs user can read them (the
			# repository checkout may live in /root).
			local wrapper=${LFS}/.yoicore/wrapper-${name}.sh
			local copy=${LFS}/.yoicore/scripts/${script}
			mkdir -p "${LFS}/.yoicore/scripts"
			install -m 0644 "${YOI_LFS_DIR}/${script}" "${copy}"
			if [[ ${tarball} == - ]]; then
				plain_wrapper "${copy}" > "${wrapper}"
			else
				package_wrapper "${LFS}/sources" "${tarball}" "${copy}" > "${wrapper}"
			fi
			chmod 0755 "${LFS}/.yoicore" "${LFS}/.yoicore/scripts"
			chmod 0644 "${wrapper}"
			# shellcheck disable=SC2046  # lfs_env is a list of VAR=value words
			logged "${name}" su lfs -s /bin/bash -c \
				"env -i $(lfs_env) /bin/bash --norc --noprofile ${wrapper}"
			;;
		host)
			logged "${name}" env LFS="${LFS}" bash -e "${YOI_LFS_DIR}/${script}"
			;;
		chroot)
			mount_kernfs
			mkdir -p "${LFS}/.yoicore/scripts"
			cp "${YOI_LFS_DIR}/${script}" "${LFS}/.yoicore/scripts/${script}"
			if [[ ${tarball} == - ]]; then
				plain_wrapper "/.yoicore/scripts/${script}" > "${LFS}/.yoicore/run.sh"
			else
				package_wrapper /sources "${tarball}" "/.yoicore/scripts/${script}" \
					> "${LFS}/.yoicore/run.sh"
			fi
			logged "${name}" in_chroot /.yoicore/run.sh
			;;
		*) die "unknown context ${ctx} for ${script}" ;;
	esac
}

while IFS=$'\t' read -r seq ctx script tarball title; do
	[[ ${seq} == \#* || -z ${seq} ]] && continue
	[[ ${seq} == 00 ]] && continue                    # host check: bootstrap/check-host.sh
	(( 10#${seq} < FROM )) && continue
	if stamp_done "${script%.sh}"; then
		continue
	fi
	msg "[${seq}] ${title}  (${ctx})"
	run_step "${seq}" "${ctx}" "${script}" "${tarball}" || die "step ${seq} failed: ${title}"
	stamp_set "${script%.sh}"
done < "${YOI_LFS_DIR}/order.tsv"

msg "stage0 complete in ${LFS} (LFS ${LFS_VERSION} chapters 5-7 + stage0 additions)"
stamp_set stage0
