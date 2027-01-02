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
#   desktop  builds @yoicore-desktop (advina, C37) as binpkgs;
#   iso      runs pipeline/make-iso.sh inside the builder: the ISO is made
#            from the stage3 and those binpkgs only, and carries the binpkgs
#            for the installer's "Desktop: advina" (C51).
#
# Like the bootstrap chain, each step builds for a time budget, then the
# builder tree (binpkgs included) is packed into a checkpoint that the next
# step unpacks.  Phases are stamped in $YOI_BUILDER/.yoicore-ci/stamps.
# Signing: with the maintainer's subkeys (Actions secrets YOI_SUBKEYS and
# YOI_KEY_PASSPHRASE) binpkgs and ISO are signed; without them it is a test
# build, unsigned, that the installer refuses.  The master key never leaves
# the maintainer (pipeline/keys/init-keys.sh).
#
# Usage (root):
#   tests/ci/images-step.sh unpack CKPT_DIR STAGE3_DIR   checkpoint, or else the stage3
#   tests/ci/images-step.sh build MINUTES                 prints state=done|continue|failed
#   tests/ci/images-step.sh pack CKPT_DIR
#   tests/ci/images-step.sh sets FIRST MINUTES [END]    binpkgs of the sets from index FIRST to END-1:
#                                                       prints next=N and state=continue|done
# ("prepare" is tests/ci/bootstrap-step.sh prepare.)
set -euo pipefail
# The workflows write the keys under umask 077; an image made with that would
# have an /etc that only root can read.
umask 022

top=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
export LFS=${YOI_BUILDER:-/mnt/yoi}
B=${LFS}
export YOI_LOGS=${YOI_LOGS:-${top}/work/ci/logs}
export YOI_JOBS=${YOI_JOBS:-$(nproc)}
STAMPS=${B}/.yoicore-ci/stamps
PHASES=(ref desktop iso)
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
		--exclude=./var/tmp/portage --exclude=./var/tmp/iso --exclude=./var/cache/distfiles \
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
	# The profile sets LC_MESSAGES=C.UTF-8: without that locale, setlocale()
	# fails and Python tools such as sphinx-build stop (fish's man pages).
	CHROOT_DIR=${B} in_chroot -c 'locale -a 2>/dev/null | grep -qix "c\.utf-\?8" ||
		localedef -i C -f UTF-8 C.UTF-8' || log "C.UTF-8 locale could not be generated"
	# yoi, yoi-installer and yoicore-branding are built from `make dist` of
	# this checkout (their SRC_URI host is a placeholder, architecture §6.5);
	# `make manifest` matches their Manifests to it.
	make -s -C "${top}" manifest GIT="git -c safe.directory=${top}"
	install -D -m 0644 "${top}"/work/dist/yoicore-linux-*.tar.gz -t "${B}/var/cache/distfiles/"
	rm -f "${B}/etc/portage/binrepos.conf/yoicore.conf"
	# installkernel refuses dracut in a chroot without a kernel command line;
	# the builder never boots its own kernel (documented override).
	mkdir -p "${B}/etc/kernel/preinst.d"
	touch "${B}/etc/kernel/preinst.d/05-check-chroot.install"
	# Until the maintainer exports the public key (docs/signing.md), the key
	# package has nothing to install: take it out of @system, as make-iso does.
	mkdir -p "${B}/etc/portage/profile"
	sed -i '/openpgp-keys-yoicore/d' "${B}/etc/portage/profile/packages" 2>/dev/null || :
	compgen -G "${top}/repo/yoicore/sec-keys/openpgp-keys-yoicore/files/*.asc" >/dev/null ||
		echo '-*sec-keys/openpgp-keys-yoicore' >> "${B}/etc/portage/profile/packages"
	mkdir -p "${B}/etc/portage/make.conf" "${B}/var/cache/distfiles" "${B}/var/cache/binpkgs"
	local sign="-binpkg-signing" key=""
	if unlock_keys; then
		sign="binpkg-signing"
		key="BINPKG_GPG_SIGNING_KEY=\"0x$(sed -n 's/^S-pkg //p' "${B}${KEYRUN}/fingerprints")!\"
BINPKG_GPG_SIGNING_GPG_HOME=\"${KEYRUN}/gnupg\""
	fi
	cat > "${B}/etc/portage/make.conf/90-ci.conf" <<-EOF
	# tests/ci/images-step.sh: no binhost; binpkgs signed only when the
	# maintainer's subkeys were given (secrets), else a test build.
	FEATURES="\${FEATURES} -getbinpkg -binpkg-request-signature ${sign} buildpkg"
	${key}
	# Users download them many times: 10 to 30 % smaller than -3, little slower to unpack.
	BINPKG_COMPRESS_FLAGS_ZSTD="-19"
	MAKEOPTS="-j${YOI_JOBS}"
	EMERGE_DEFAULT_OPTS="\${EMERGE_DEFAULT_OPTS} --usepkg --jobs=1 --load-average=${YOI_JOBS}"
	EOF
	# The MD5 of every file goes with the package (yoi2/src/gpkg.rs, SUMS): each
	# computer that installs it spares a third of the work. Here ${D} is
	# exactly what goes in.
	cat > "${B}/etc/portage/bashrc" <<-'EOF'
	if [[ ${MISC_FUNCTIONS_ARGS} == *__dyn_package* ]]; then
		( set -o pipefail; cd "${D}" && find . -type f -print0 | LC_ALL=C sort -z | xargs -0 -r md5sum ) \
			> "${PORTAGE_BUILDDIR}/build-info/yoi.md5" || die "yoi.md5"
	fi
	EOF
}

# Signing subkeys (architecture §9) from the files named by YOI_SUBKEYS_FILE and
# YOI_PASSPHRASE_FILE (Actions secrets written by images.yml).  They live in
# the builder's /run (tmpfs): never in a checkpoint.  Returns 1 without keys.
KEYRUN=/run/yoicore-keys
unlock_keys() {
	[[ -s ${YOI_SUBKEYS_FILE:-} && -s ${YOI_PASSPHRASE_FILE:-} ]] || return 1
	mkdir -p "${B}/run/lock" # a new tmpfs: make.globals signs under a lock file there
	install -d -m 0700 "${B}${KEYRUN}" "${B}${KEYRUN}/gnupg"
	install -m 0600 "${YOI_SUBKEYS_FILE}" "${B}${KEYRUN}/subkeys.asc"
	install -m 0600 "${YOI_PASSPHRASE_FILE}" "${B}${KEYRUN}/passphrase"
	CHROOT_DIR=${B} in_chroot -c "GNUPGHOME=${KEYRUN}/gnupg /yoicore-src/pipeline/keys/ci-unlock.sh \
		${KEYRUN}/subkeys.asc ${KEYRUN}/passphrase" > "${B}${KEYRUN}/fingerprints"
	rm -f "${B}${KEYRUN}/subkeys.asc" "${B}${KEYRUN}/passphrase"
	# Portage verifies each binpkg right after signing it, with this keyring.
	local pub
	pub=$(find "${top}/repo/yoicore/sec-keys/openpgp-keys-yoicore/files" -name '*.asc' 2>/dev/null | sort | tail -1)
	[[ -n ${pub} ]] || die "subkeys given but no public key in sec-keys/openpgp-keys-yoicore/files"
	CHROOT_DIR=${B} in_chroot -c "/yoicore-src/pipeline/keys/init-verify-keyring.sh \
		/yoicore-src/${pub#"${top}/"} /etc/portage/gnupg"
	log "signing with $(tr '\n' ' ' < "${B}${KEYRUN}/fingerprints")"
}

phase_ref() {
	CHROOT_DIR=${B} in_chroot -c "emerge --verbose --update --deep --newuse @yoicore-reference"
}

phase_iso() {
	local own="app-admin/yoi app-admin/yoi-installer app-misc/yoicore-branding app-misc/yoicore-sets"
	# make-iso installs from binpkgs only: these and all they need must have the
	# options of this checkout's profile (USE changes since the stage3), and a
	# resumed chain does not run the phases above again.
	# lvm2 (dmsetup for dracut's dmsquash-live), iwd and chrony are in none of their sets.
	CHROOT_DIR=${B} in_chroot -c "emerge --verbose --oneshot --update --deep --newuse @system ${own} \
		sys-fs/lvm2 net-wireless/iwd sys-fs/squashfs-tools sys-fs/btrfs-progs sys-fs/cryptsetup dev-vcs/git net-misc/openssh net-misc/chrony \
		sys-kernel/installkernel sys-kernel/dracut sys-kernel/vanilla-kernel sys-kernel/linux-firmware \
		sys-firmware/intel-microcode"
	# Our own packages keep version 0.1.0 while their sources (make dist of
	# this checkout) change: rebuild them, or --usepkg reuses a stale binpkg.
	CHROOT_DIR=${B} in_chroot -c "emerge --verbose --oneshot --usepkg-exclude='${own}' ${own}"
	local iso_key=""
	if [[ -s ${B}${KEYRUN}/fingerprints ]]; then
		iso_key="GNUPGHOME=${KEYRUN}/gnupg YOI_ISO_KEY=$(sed -n 's/^S-iso //p' "${B}${KEYRUN}/fingerprints")"
		# The checkpoint has binpkgs from before the keys: a signed ISO refuses them.
		# Then a new index: Portage trusts the old sizes and checksums, and had
		# set the files aside that did not match (each is verified by sign_dir).
		CHROOT_DIR=${B} in_chroot -c "cd /var/cache/binpkgs &&
			find . -name '*.gpkg.tar._checksum_failure_.*' -exec sh -c 'mv -n \"\$1\" \"\${1%%._checksum_failure_.*}\"' _ {} \;"
		sign_dir /var/cache/binpkgs
		CHROOT_DIR=${B} in_chroot -c "rm -f /var/cache/binpkgs/Packages && emaint binhost --fix"
	fi
	CHROOT_DIR=${B} in_chroot -c "cd /yoicore-src && ${iso_key} STAGE3=/var/lib/yoicore-ci/stage3.tar.zst \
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

# --- sets: binpkgs of every package set (C54) -------------------------------------
# A chain of steps, each from the stage3: the published binhost is the
# checkpoint (getbinpkg), so a step fetches what earlier steps built, builds
# the next sets in the order of the roadmap table for its time budget, and
# publishes (pipeline/publish-binhost.sh in .github/workflows/binpkgs.yml).
SETS_NEXT=${B}/.yoicore-ci/sets-next

set_list() {
	{
		# shellcheck disable=SC2016 # backquotes of the Markdown table
		grep -oE '^\| `@yoicore-[a-z0-9-]+`' "${top}/docs/roadmap.md" | grep -oE 'yoicore-[a-z0-9-]+'
		find "${top}/repo/yoicore/sets" -maxdepth 1 -type f -printf '%f\n' | sort
	} | awk '!seen[$0]++' | while read -r s; do
		[[ -f ${top}/repo/yoicore/sets/${s} ]] && echo "${s}"
	done
}

# build_set NAME FILE OPTIONS: one set.  A package that makes emerge refuse the whole set is set aside and built alone after it,
# without being installed: what it blocks may be there.  When emerge refuses a set
# without a member to blame (a conflict between dependencies), each half is tried.
build_set() {
	local name=$1 file=$2 opts=$3 out rc=0 p found aside=() started members half i atom
	out=$(mktemp)
	for _ in $(seq 20); do
		rc=0
		CHROOT_DIR=${B} in_chroot -c "emerge --keep-going ${opts} --jobs=3 \
			--load-average=${YOI_JOBS} ${aside[*]/#/--exclude=} @${name}" 2>&1 | tee "${out}" || rc=$?
		(( rc )) || break
		found=$(python3 "${top}/tools/emerge_culprit.py" "${file}" < "${out}")
		[[ -n ${found} && " ${aside[*]} " != *" ${found} "* ]] || break
		log "set aside: ${found}"
		read -ra found <<< "${found}"
		aside+=("${found[@]}")
	done
	started=$(grep -ac '^>>> \(Emerging\|Installing\|Completed\|Failed\)' "${out}" || true)
	rm -f "${out}"
	if (( rc && ! started )); then
		mapfile -t members < <(grep -E '^[^#[:space:]]' "${file}" | grep -vxFf <(printf '%s\n' "${aside[@]:-none}"))
		if (( ${#members[@]} > 1 )); then
			rc=0 half=$(( (${#members[@]} + 1) / 2 ))
			log "${name}: refused as a whole, trying two halves of ${#members[@]}"
			mkdir -p "${B}/etc/portage/sets"
			for i in 0 1; do
				p=${B}/etc/portage/sets/ci-part${i}-${BASHPID}-${#members[@]}
				printf '%s\n' "${members[@]:i * half:half}" > "${p}"
				build_set "${p##*/}" "${p}" "${opts}" || rc=1
			done
		else
			log "refused: ${members[*]}"
		fi
	fi
	for p in "${aside[@]}"; do
		for atom in $(grep -P "^=\Q${p}\E-\d" "${file}" || echo "${p}"); do # the version that the list names
			# Not installed here: a runtime dependency may block the builder's own packages (qpaeq: pulseaudio-daemon, pipewire).
			CHROOT_DIR=${B} in_chroot -c "{ emerge --oneshot --onlydeps ${atom} ||
				emerge --oneshot --onlydeps --onlydeps-with-rdeps=n ${atom}; } && emerge --buildpkgonly ${atom}" ||
				{ log "failed alone: ${atom}"; rc=1; }
		done
	done
	return "${rc}"
}

run_sets() {
	local from=$1 to=$2 i rc sets
	setup_builder
	# The binhost as published.  Not verified here, even with the key: it holds
	# unsigned binpkgs until sign-binhost.yml has gone over them (C73).
	install -D -m 0644 "${top}/config/client/etc/portage/binrepos.conf/yoicore.conf" \
		"${B}/etc/portage/binrepos.conf/yoicore.conf"
	sed -i 's/^verify-signature = true/verify-signature = false/' "${B}/etc/portage/binrepos.conf/yoicore.conf"
	# shellcheck disable=SC2016 # ${FEATURES} is for Portage
	echo 'FEATURES="${FEATURES} getbinpkg"' > "${B}/etc/portage/make.conf/91-sets.conf"
	# The kernel of the builder says nothing about the user's.
	echo 'CHECKCONFIG_DONOTHING="1"' >> "${B}/etc/portage/make.conf/91-sets.conf"
	# @system as installed systems have it (make-iso), from the binhost.
	CHROOT_DIR=${B} in_chroot -c "emerge --update --deep --newuse @system" ||
		log "@system update failed: building the sets anyway"
	# Checked by pkg_pretend, before any dependency is installed (kokkos, pxz, ucx).
	CHROOT_DIR=${B} in_chroot -c "emerge --oneshot --noreplace llvm-runtimes/openmp" ||
		log "no OpenMP runtime: building the sets anyway"
	if [[ ${from} == */* ]]; then # packages to try, not a set index; rebuilt when the stage3 has them
		mkdir -p "${B}/etc/portage/sets"
		tr ' ' '\n' <<< "${from}" > "${B}/etc/portage/sets/ci-list"
		if [[ -n ${YOI_CCACHE:-} ]]; then # a package that outlasts a step: the next one replays its compiler runs
			CHROOT_DIR=${B} in_chroot -c "emerge --oneshot --noreplace dev-util/ccache &&
				for c in clang{,++}{,-22}; do ln -sf /usr/bin/ccache /usr/lib/ccache/bin/\$c; done"
			mkdir -p "${B}/var/cache/ccache"
			# umask: a recipe that asks the compiler something as root would leave directories that the build cannot write
			printf 'max_size = 8G\numask = 000\ncompiler_check = content\nsloppiness = pch_defines,time_macros,include_file_mtime,include_file_ctime\n' \
				> "${B}/var/cache/ccache/ccache.conf"
			# shellcheck disable=SC2016 # ${FEATURES} is for Portage
			printf 'FEATURES="${FEATURES} ccache"\nCCACHE_DIR="/var/cache/ccache"\n' >> "${B}/etc/portage/make.conf/91-sets.conf"
			mkdir -p "${B}/etc/portage/env" "${B}/etc/portage/package.env"
			echo 'FEATURES="-ccache"' > "${B}/etc/portage/env/no-ccache.conf"
			echo "dev-java/openjdk no-ccache.conf" > "${B}/etc/portage/package.env/no-ccache" # its ebuild refuses ccache
		fi
		build_set ci-list "${B}/etc/portage/sets/ci-list" --oneshot || log "some packages failed"
		echo "done" > "${SETS_NEXT}"
		return
	fi
	mapfile -t sets < <(set_list)
	for ((i = from; i < ${#sets[@]} && i < to; i++)); do
		echo "${i}" > "${SETS_NEXT}"
		log "set ${i}/${#sets[@]}: @${sets[i]}"
		rc=0
		build_set "${sets[i]}" "${top}/repo/yoicore/sets/${sets[i]}" --noreplace || rc=$?
		printf '%s %s\n' "${sets[i]}" "${rc}" >> "${YOI_LOGS}/sets-result.txt"
		echo "$((i + 1))" > "${SETS_NEXT}"
	done
	echo "done" > "${SETS_NEXT}"
}

build_sets() {
	local from=$1 minutes=$2 to=$3 pid waited=0 next timeout=0
	mkdir -p "${YOI_LOGS}" "${B}/.yoicore-ci"
	echo "${from}" > "${SETS_NEXT}"
	setsid "$0" sets-run "${from}" "${to}" > "${YOI_LOGS}/sets.log" 2>&1 &
	pid=$!
	while kill -0 "${pid}" 2>/dev/null && (( waited < minutes * 60 )); do
		sleep 30; waited=$((waited + 30))
	done
	if kill -0 "${pid}" 2>/dev/null; then
		log "time budget (${minutes} min) reached: stopping the build"
		kill -TERM -- "-${pid}" 2>/dev/null || true
		for _ in $(seq 24); do kill -0 "${pid}" 2>/dev/null || break; sleep 5; done
		kill -KILL -- "-${pid}" 2>/dev/null || true
		timeout=1
	fi
	wait "${pid}" 2>/dev/null || true
	# Keep the build logs of failed packages (artifact names cannot hold ':').
	mkdir -p "${YOI_LOGS}/failed"
	grep -rl --include='*.log' ' ERROR: .* failed' "${B}/var/log/portage/build" 2>/dev/null |
		while read -r f; do install -m 0644 "${f}" "${YOI_LOGS}/failed/$(basename "${f}" | tr ':' '_')"; done || true # grep fails when nothing failed
	unmount_builder
	tail -n 30 "${YOI_LOGS}/sets.log" >&2
	next=$(cat "${SETS_NEXT}")
	# Not SETS_NEXT: stopping emerge lets run_sets write "done" before it dies.
	if [[ ${from} == */* ]] && (( timeout )); then
		echo "next=${from}" # the list again: what is published is fetched
		echo "state=continue"
		return
	fi
	if [[ ${next} == "done" ]]; then
		echo "state=done"
		return
	fi
	if (( ! timeout )); then
		log "the set build stopped before its time budget"
		echo "state=failed"
		return
	fi
	# A set that alone outlasts a whole step would come back forever: skip it.
	if (( next == from )); then
		log "no set finished in this step: skipping @$(set_list | sed -n "$((from + 1))p")"
		next=$((from + 1))
	fi
	echo "next=${next}"
	echo "state=continue"
}

# Sign the binpkgs of DIR in place (sign-binhost.yml), then let Portage check
# each signature: one that is missing or wrong stops the run.
sign_binpkgs() {
	local dir=/var/tmp/sign
	setup_builder
	[[ -s ${B}${KEYRUN}/fingerprints ]] || die "no signing key (docs/signing.md)"
	mkdir -p "${B}${dir}"
	mount --bind "$1" "${B}${dir}"
	sign_dir "${dir}"
	unmount_builder
}

sign_dir() { # directory inside the builder; needs unlock_keys
	CHROOT_DIR=${B} in_chroot -c "set -e
		tool=\$(find /usr/lib/portage /usr/lib/python-exec /usr/bin -name gpkg-sign | head -1)
		[[ -n \${tool} ]]
		cd $1
		all() { find . -name '*.gpkg.tar' -print0 | xargs -0 -r -n 1 -P ${YOI_JOBS} \"\$@\" > /dev/null; }
		all \${tool} --allow-unsigned --skip-signed
		export FEATURES='binpkg-request-signature'
		all \${tool} --skip-signed"
}

case ${1:-} in
	unpack) unpack "${2:?checkpoint dir}" "${3:?stage3 dir}" ;;
	pack) pack "${2:?checkpoint dir}" ;;
	build) build "${2:?minutes}" ;;
	run) run_phases ;;
	sets) build_sets "${2:?first set index}" "${3:?minutes}" "${4:-9999}" ;;
	sign) sign_binpkgs "${2:?directory of binpkgs}" ;;
	sets-run) run_sets "${2:?first set index}" "${3:?end index}" ;;
	*) sed -n '4,29p' "$0"; exit 1 ;;
esac
