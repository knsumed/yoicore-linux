#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# One step of the image chain on a GitHub-hosted runner (roadmap J2-J4,
# .github/workflows/images.yml), after the bootstrap chain produced a stage3.
# The stage3 is unpacked into a builder tree ($YOI_BUILDER), which then:
#
#   ref      builds @yoicore-reference (kernel, dracut, GRUB, ISO tools,
#            installer) as binpkgs;
#   iso      runs pipeline/make-iso.sh inside the builder: the ISO is made
#            from the stage3 and those binpkgs only;
#   desktop  builds @yoicore-desktop (advina, C37) as binpkgs.
#
# Like the bootstrap chain, each step builds for a time budget, then the
# builder tree (binpkgs included) is packed into a checkpoint that the next
# step unpacks.  Phases are stamped in $YOI_BUILDER/.yoicore-ci/stamps.
# CI builds are test builds: binpkgs and the ISO are not signed (the signing
# keys stay offline with the maintainer, pipeline/keys/init-keys.sh).
#
# Usage (root):
#   tests/ci/images-step.sh unpack CKPT_DIR STAGE3_DIR   checkpoint, or else the stage3
#   tests/ci/images-step.sh build MINUTES                 prints state=done|continue|failed
#   tests/ci/images-step.sh pack CKPT_DIR
# ("prepare" is tests/ci/bootstrap-step.sh prepare.)
set -euo pipefail

top=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
export LFS=${YOI_BUILDER:-/mnt/yoi}
B=${LFS}
export YOI_LOGS=${YOI_LOGS:-${top}/work/ci/logs}
export YOI_JOBS=${YOI_JOBS:-$(nproc)}
STAMPS=${B}/.yoicore-ci/stamps
PHASES=(ref iso desktop)
# shellcheck source=../../bootstrap/lib.sh
source "${top}/bootstrap/lib.sh"

log() { printf '[ci] %s\n' "$*" >&2; }

unmount_builder() {
	local m
	while read -r m; do
		umount -l "${m}" 2>/dev/null || true
	done < <(findmnt -n -l -o TARGET | grep "^${B}/" | sort -r)
}

unpack() {
	local ckpt=$1 s3dir=$2 s3
	mkdir -p "${B}"
	if [[ -f ${ckpt}/builder.tar.zst ]]; then
		log "unpacking checkpoint ($(du -h "${ckpt}/builder.tar.zst" | cut -f1))"
		zstd -dc "${ckpt}/builder.tar.zst" | tar -x --numeric-owner --xattrs \
			--xattrs-include='*' --acls -p -C "${B}"
		rm -f "${ckpt}/builder.tar.zst"
	else
		s3=$(find "${s3dir}" -name 'stage3-yoicore-*.tar.zst' | head -1)
		[[ -n ${s3} ]] || die "no stage3 in ${s3dir}"
		(cd "$(dirname "${s3}")" && sha256sum --check --quiet "$(basename "${s3}").sha256")
		log "unpacking ${s3}"
		tar -x --numeric-owner --xattrs --xattrs-include='*.*' --acls -p \
			-f "${s3}" -C "${B}"
		# make-iso.sh starts from the same stage3 as the builder.
		install -D -m 0644 "${s3}" "${B}/var/lib/yoicore-ci/stage3.tar.zst"
	fi
	log "stamps: $(find "${STAMPS}" -type f -printf '%f ' 2>/dev/null)"
}

pack() {
	local ckpt=$1
	unmount_builder
	mkdir -p "${ckpt}"
	log "packing checkpoint"
	tar -c --numeric-owner --xattrs --xattrs-include='*' --acls -C "${B}" \
		--exclude=./var/tmp/portage --exclude=./var/cache/distfiles \
		--exclude=./yoicore-src --exclude=./var/db/repos/yoicore --exclude=./tmp/* . |
		zstd -T0 -3 -q -o "${ckpt}/builder.tar.zst"
	chmod 644 "${ckpt}/builder.tar.zst"
	log "checkpoint: $(du -h "${ckpt}/builder.tar.zst" | cut -f1)"
}

# The builder sees this checkout's ebuild repository and sources, and builds
# unsigned binpkgs without a binhost.
setup_builder() {
	mount_kernfs "${B}"
	local d
	for d in var/db/repos/yoicore yoicore-src; do mkdir -p "${B}/${d}"; done
	mountpoint -q "${B}/var/db/repos/yoicore" || mount --bind "${top}/repo/yoicore" "${B}/var/db/repos/yoicore"
	mountpoint -q "${B}/yoicore-src" || mount --bind "${top}" "${B}/yoicore-src"
	cp -L /etc/resolv.conf "${B}/etc/resolv.conf"
	rm -f "${B}/etc/portage/binrepos.conf/yoicore.conf"
	mkdir -p "${B}/etc/portage/make.conf" "${B}/var/cache/distfiles" "${B}/var/cache/binpkgs"
	cat > "${B}/etc/portage/make.conf/90-ci.conf" <<-EOF
	# tests/ci/images-step.sh: test build, no binhost, unsigned binpkgs.
	FEATURES="\${FEATURES} -getbinpkg -binpkg-request-signature -binpkg-signing buildpkg"
	MAKEOPTS="-j${YOI_JOBS}"
	EMERGE_DEFAULT_OPTS="\${EMERGE_DEFAULT_OPTS} --usepkg --jobs=1 --load-average=${YOI_JOBS}"
	EOF
}

phase_ref() {
	CHROOT_DIR=${B} in_chroot -c "emerge --verbose --update --deep --newuse @yoicore-reference"
}

phase_iso() {
	CHROOT_DIR=${B} in_chroot -c "cd /yoicore-src && STAGE3=/var/lib/yoicore-ci/stage3.tar.zst \
		PKGDIR=/var/cache/binpkgs OUT=/yoicore-src/work/iso-out WORK=/var/tmp/iso \
		pipeline/make-iso.sh && rm -rf /var/tmp/iso"
}

phase_desktop() {
	CHROOT_DIR=${B} in_chroot -c "emerge --verbose --update --deep --newuse @yoicore-desktop"
}

run_phases() {
	setup_builder
	local p
	for p in "${PHASES[@]}"; do
		[[ -f ${STAMPS}/${p} ]] && continue
		log "phase ${p}"
		"phase_${p}" 2>&1 | tee "${YOI_LOGS}/img-${p}.log"
		mkdir -p "${STAMPS}"
		date -u +%FT%TZ > "${STAMPS}/${p}"
	done
}

build() {
	local minutes=$1 pid rc=0 waited=0
	mkdir -p "${YOI_LOGS}"
	# Own session, so the whole build (chroot, emerge, make) can be stopped.
	setsid "$0" run > "${YOI_LOGS}/images.log" 2>&1 &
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
	unmount_builder
	tail -n 30 "${YOI_LOGS}/images.log" >&2
	if [[ -f ${STAMPS}/${PHASES[-1]} ]]; then
		echo "state=done"
	elif (( rc == 124 )); then
		echo "state=continue"
	else
		log "build failed (rc=${rc})"
		echo "state=failed"
	fi
}

case ${1:-} in
	unpack) unpack "${2:?checkpoint dir}" "${3:?stage3 dir}" ;;
	pack) pack "${2:?checkpoint dir}" ;;
	build) build "${2:?minutes}" ;;
	run) run_phases ;;
	*) sed -n '4,27p' "$0"; exit 1 ;;
esac
