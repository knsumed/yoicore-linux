#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# From stage0 (LFS chapters 5-7) to a Portage-built yoiCore stage3
# (architecture §4, roadmap J1-J2).
#
#   1. host    copy ::yoicore and Portage's source into stage0
#   2. chroot  build and install Portage (meson from the LFS sources)
#   3. chroot  configure Portage for bootstrap (GCC, no sandbox yet,
#              package.provided for the LFS temporary tools)
#   4. host    fetch every source archive (pipeline/fetch-distfiles.sh)
#   5. chroot  build sys-apps/sandbox, then enable the sandbox features
#   6. chroot  emerge @system into a clean ROOT (/var/tmp/stage3)
#   7. stage3  build the LLVM toolchain with GCC, then switch to Clang
#   8. stage3  (optional, YOI_EMPTYTREE=1) rebuild @system with Clang
#   9. host    pack stage3-yoicore-<date>.tar.zst + SHA256
#
# Resumable: each phase leaves a stamp in $LFS/.yoicore/stamps.
#
# Usage (root, after bootstrap/build-stage0.sh):
#   LFS=/mnt/lfs PORTAGE_SRC=~/src/portage bootstrap/stage0-to-stage3.sh
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

PORTAGE_VERSION=3.0.84
PORTAGE_URL="https://gitweb.gentoo.org/proj/portage.git/snapshot/portage-${PORTAGE_VERSION}.tar.bz2"
# SHA512 from the Gentoo Manifest of sys-apps/portage (gentoo@fd46fd02).
PORTAGE_SHA512=8d89ac990af34da63c120b6fac6b28fa7257aa406364033d9b5f5c2c61c8de2e980acbc98e7aa26e462cb35cfde83dbdff1ff577ea2a7a39f5517feac7290caf
MESON_TARBALL=meson-1.8.3.tar.gz           # from the LFS 12.4 sources
STAGE3=/var/tmp/stage3                     # inside stage0
LLVM_TOOLCHAIN=(llvm-core/llvm llvm-core/clang llvm-core/lld llvm-runtimes/compiler-rt)
OUT=${OUT:-${YOI_TOP}/work/stage3}

require_root
stamp_done stage0 || die "stage0 is not complete (run bootstrap/build-stage0.sh first)"
PORTAGE_CFG=${YOI_TOP}/bootstrap/portage

cleanup() {
	umount_kernfs "${LFS}${STAGE3}" || true
	for d in var/db/repos/yoicore var/cache/distfiles var/cache/binpkgs; do
		if mountpoint -q "${LFS}${STAGE3}/${d}"; then umount "${LFS}${STAGE3}/${d}" || true; fi
	done
	umount_kernfs
}
trap cleanup EXIT

phase() { # name function
	if stamp_done "s3-$1"; then return 0; fi
	msg "phase: $1"
	# Plain command (see logged): a failure stops the script here, unstamped.
	logged "s3-$1" "$2"
	stamp_set "s3-$1"
}

# --- 1 ------------------------------------------------------------------------------
copy_inputs() {
	mkdir -p "${LFS}/var/db/repos" "${LFS}/var/cache/distfiles" "${LFS}/var/cache/binpkgs"
	rm -rf "${LFS}/var/db/repos/yoicore"
	cp -a "${YOI_TOP}/repo/yoicore" "${LFS}/var/db/repos/yoicore"
	local tb="${LFS}/sources/portage-${PORTAGE_VERSION}.tar.bz2"
	# Gentoo's mirror first: gitweb refuses many cloud hosts (HTTP 503).
	[[ -f ${tb} ]] || fetch_first "${tb}" \
		"$(gentoo_mirror_url "portage-${PORTAGE_VERSION}.tar.bz2")" "${PORTAGE_URL}"
	echo "${PORTAGE_SHA512}  ${tb}" | sha512sum --check --quiet
}

# --- 2 ------------------------------------------------------------------------------
install_portage() {
	cat > "${LFS}/.yoicore/portage-install.sh" <<-EOF
	set -e
	cd /sources
	rm -rf meson-src portage-${PORTAGE_VERSION}
	mkdir meson-src && tar -xf ${MESON_TARBALL} -C meson-src --strip-components=1
	tar -xf portage-${PORTAGE_VERSION}.tar.bz2
	cd portage-${PORTAGE_VERSION}
	python3 /sources/meson-src/meson.py setup --prefix=/usr --sysconfdir=/etc \\
	    -Dsystem-wide=true -Ddoc=false -Dapidoc=false -Drsync-verify=false build
	ninja -C build install
	cd /sources && rm -rf meson-src portage-${PORTAGE_VERSION}
	# Portage's scripts start with "#!/usr/bin/env python" and fall back to
	# /usr/bin/python (Gentoo's ebuild rewrites them); LFS installs python3 only.
	ln -sfn python3 /usr/bin/python
	# portage user and group (uid/gid 250), written like LFS chapter 7 does:
	# stage0 has no shadow utilities yet.
	grep -q '^portage:' /etc/group  || echo 'portage:x:250:' >> /etc/group
	grep -q '^portage:' /etc/passwd || \\
	    echo 'portage:x:250:250:portage:/var/lib/portage/home:/usr/bin/false' >> /etc/passwd
	mkdir -p /var/lib/portage/home && chown 250:250 /var/lib/portage/home
	emerge --version
	EOF
	mount_kernfs
	in_chroot -e /.yoicore/portage-install.sh
}

# Run before every later phase, not stamped: a build resumed from an older
# checkpoint gets the current ::yoicore and these stage0 fixes too.
#  - meson stays installed: package.provided lists it, so that Portage does
#    not rebuild it with a Python that does not exist yet (dev-lang/python ->
#    elt-patches -> gentoo-functions -> meson -> dev-lang/python).
#  - Portage's scripts run the Python they were installed for.  The "system"
#    phase builds dev-lang/python:3.14 and dev-lang/python-exec into "/", and
#    python-exec turns /usr/bin/python{,3} into a wrapper for 3.14, which has
#    no Portage modules.
refresh_stage0() {
	rm -rf "${LFS}/var/db/repos/yoicore"
	cp -a "${YOI_TOP}/repo/yoicore" "${LFS}/var/db/repos/yoicore"
	cat > "${LFS}/.yoicore/stage0-tools.sh" <<-'EOF'
	set -euo pipefail
	meson_tarball=$1
	pydir=$(echo /usr/lib/python3.*/site-packages/portage)
	pyver=${pydir#/usr/lib/}; pyver=${pyver%%/*}          # e.g. python3.13
	[[ -x /usr/bin/${pyver} ]]
	if [[ ! -f /usr/lib/meson/meson.py ]]; then
	    rm -rf /usr/lib/meson && mkdir -p /usr/lib/meson
	    tar -xf "/sources/${meson_tarball}" -C /usr/lib/meson --strip-components=1
	fi
	# Like Gentoo's python-exec wrapper: run on ${EPYTHON} when an ebuild sets
	# it, so find_installation() targets the Python being built for.
	printf '#!/bin/sh\npy=/usr/bin/${EPYTHON:-%s}\n[ -x "$py" ] || py=/usr/bin/%s\nexec "$py" /usr/lib/meson/meson.py "$@"\n' \
	    "${pyver}" "${pyver}" > /usr/bin/meson
	chmod 0755 /usr/bin/meson
	# Nothing left to pin after the first run: grep finds no file then.
	mapfile -t scripts < <(grep -rlE '^#!/usr/bin/env python3?$' \
	    /usr/bin /usr/sbin /usr/lib/portage/bin | xargs -r grep -l portage || true)
	if (( ${#scripts[@]} )); then
	    sed -i -E "1s|^#!/usr/bin/env python3?$|#!/usr/bin/${pyver}|" "${scripts[@]}"
	fi
	# LFS numbers messagebus 18, acct-group/messagebus 101: sys-apps/dbus must
	# see the final one, its setuid helper belongs to that group.
	sed -i -E 's/^(messagebus:x:)18:18:/\1101:101:/' /etc/passwd
	sed -i -E 's/^(messagebus:x:)18:/\1101:/' /etc/group
	# acct-user/* run usermod, which needs shadow files; LFS chapter 7 writes
	# /etc/passwd and /etc/group by hand and only runs pwconv in chapter 8.
	[[ -f /etc/shadow ]] || pwconv
	[[ -f /etc/gshadow ]] || grpconv
	# app-arch/bzip2's pkg_postinst links bzip2, bunzip2 and bzcat to
	# bzip2-reference unless they are links already; LFS installs them as
	# files.  Keep LFS's bzip2, as links (app-alternatives/bzip2 is provided).
	if [[ -f /usr/bin/bzip2 && ! -h /usr/bin/bzip2 ]]; then
	    mv /usr/bin/bzip2 /usr/bin/bzip2-lfs
	    for x in bzip2 bunzip2 bzcat; do ln -sfn bzip2-lfs "/usr/bin/${x}"; done
	fi
	# build-docbook-catalog calls "getopt-long" when has_version does not see
	# util-linux (provided): LFS's getopt is util-linux's.
	[[ -e /usr/bin/getopt-long ]] || ln -s getopt /usr/bin/getopt-long
	# Portage runs GNU tar as "gtar" (Gentoo's app-arch/tar installs it so);
	# LFS installs it as "tar".
	[[ -e /usr/bin/gtar ]] || ln -s tar /usr/bin/gtar
	# Likewise "gmake" (sys-devel/make): media-libs/freetype exports GNUMAKE=gmake.
	[[ -e /usr/bin/gmake ]] || ln -s make /usr/bin/gmake
	# glibc and gcc ebuilds call the toolchain as ${CHOST}-gcc etc.; LFS's
	# temporary toolchain has the plain names only.
	for x in gcc g++ c++ cpp gcc-ar gcc-nm gcc-ranlib ar as ld ld.bfd nm \
	         objcopy objdump ranlib readelf size strings strip; do
	    if [[ -e "/usr/bin/${x}" && ! -e "/usr/bin/x86_64-pc-linux-gnu-${x}" ]]; then
	        ln -s "${x}" "/usr/bin/x86_64-pc-linux-gnu-${x}"
	    fi
	done
	x86_64-pc-linux-gnu-gcc --version | head -n 1
	gtar --version | head -n 1
	meson --version
	emerge --version
	EOF
	mount_kernfs
	in_chroot -e /.yoicore/stage0-tools.sh "${MESON_TARBALL}"
	bootstrap_files
}

# --- 3 ------------------------------------------------------------------------------
# Files that only exist while @system is built from stage0: the LFS tools as
# package.provided, and bootstrap-only USE changes that break build cycles.
# Also called by build_system_root, so a resumed build picks up changes made
# after its "configure" phase was stamped.
bootstrap_files() {
	local etc="${LFS}/etc/portage"
	mkdir -p "${etc}/profile" "${etc}/package.use"
	{
		echo "# Generated from bootstrap/portage/stage0-provided.tsv: LFS temporary tools."
		awk -F'\t' '!/^#/ && NF == 2 { print $2 }' "${PORTAGE_CFG}/stage0-provided.tsv"
	} > "${etc}/profile/package.provided"
	install -m 0644 "${PORTAGE_CFG}/package.use.bootstrap" "${etc}/package.use/00-bootstrap"
	install -m 0644 "${PORTAGE_CFG}/package.use.stage0" "${etc}/package.use/01-stage0"
	# Again on every resume, so a checkpoint gets the current version.
	install -m 0644 "${PORTAGE_CFG}/make.conf.bootstrap" "${etc}/make.conf/00-bootstrap.conf"
	# sec-keys/openpgp-keys-yoicore installs the maintainer's public key, made
	# offline by pipeline/keys/init-keys.sh; until it is exported into the
	# ebuild's files/, leave the package out of @system rather than fail.
	if compgen -G "${LFS}/var/db/repos/yoicore/sec-keys/openpgp-keys-yoicore/files/*.asc" >/dev/null; then
		rm -f "${etc}/profile/packages"
	else
		echo '-*sec-keys/openpgp-keys-yoicore' > "${etc}/profile/packages"
	fi
}

configure_portage() {
	local etc="${LFS}/etc/portage"
	mkdir -p "${etc}/make.conf" "${etc}/repos.conf" "${etc}/profile" "${etc}/env" \
		"${etc}/package.env" "${etc}/package.use"
	[[ -f "${etc}/make.conf" ]] && die "${etc}/make.conf must be a directory"
	install -m 0644 "${PORTAGE_CFG}/make.conf.bootstrap" "${etc}/make.conf/00-bootstrap.conf"
	install -m 0644 "${PORTAGE_CFG}/repos.conf" "${etc}/repos.conf/yoicore.conf"
	ln -sfn ../../var/db/repos/yoicore/profiles/yoicore/amd64 "${etc}/make.profile"
	bootstrap_files
	echo "MAKEOPTS=\"-j${YOI_JOBS}\"" > "${etc}/make.conf/10-jobs.conf"
}

# The stage3 ROOT gets its own configuration root (emerge --config-root): the
# package.provided above describes stage0's "/" only.  With one configuration
# for both, Portage would leave glibc, bash, coreutils, ... out of the stage3
# ("will not be merged because they are listed in package.provided").
stage3_config() {
	local etc="${LFS}${STAGE3}/etc/portage"
	rm -rf "${etc}"
	mkdir -p "${LFS}${STAGE3}/etc"
	cp -a "${LFS}/etc/portage" "${etc}"
	rm -f "${etc}/profile/package.provided"
	rm -f "${etc}/package.use/01-stage0"
	install -m 0644 "${PORTAGE_CFG}/bashrc.stage3" "${etc}/bashrc"
	# Absolute: the relative link of stage0 would point inside the ROOT.
	ln -sfn /var/db/repos/yoicore/profiles/yoicore/amd64 "${etc}/make.profile"
}

# --- 4 ------------------------------------------------------------------------------
fetch_all() {
	local bash53
	bash53=$("${YOI_TOP}/pipeline/host-bash.sh")
	: "${PORTAGE_SRC:?set PORTAGE_SRC to a Portage checkout (host-side fetch)}"
	refresh_stage0
	# yoi, yoi-installer and yoicore-branding are built from `make dist` of
	# this tree (their SRC_URI host is a placeholder, architecture §6.5).
	make -s -C "${YOI_TOP}" dist GIT="git -c safe.directory=${YOI_TOP}"
	install -m 0644 "${YOI_TOP}"/work/dist/yoicore-linux-*.tar.gz "${LFS}/var/cache/distfiles/"
	DISTDIR="${LFS}/var/cache/distfiles" YOI_BASH="${bash53}" \
		"${YOI_TOP}/pipeline/fetch-distfiles.sh" @system "${LLVM_TOOLCHAIN[@]}"
}

# --- 5 ------------------------------------------------------------------------------
build_sandbox() {
	refresh_stage0
	# From an earlier failed attempt: no sandbox binary yet.
	rm -f "${LFS}/etc/portage/make.conf/20-sandbox.conf"
	in_chroot -c "emerge --oneshot --verbose sys-apps/sandbox"
	cat > "${LFS}/etc/portage/make.conf/20-sandbox.conf" <<-'EOF'
	# sys-apps/sandbox is installed: re-enable isolation (architecture §7).
	FEATURES="sandbox usersandbox userpriv network-sandbox ipc-sandbox pid-sandbox"
	EOF
	in_chroot -c "emerge --info | grep -E '^FEATURES=.*\\<sandbox\\>.*\\<usersandbox\\>'"
}

# --- 6 ------------------------------------------------------------------------------
# Rebuilds, in "/", the packages that installed Perl modules for another perl
# than the current one (a checkpoint made before dev-lang/perl left
# package.provided has them).  Same job as perl-cleaner --modules, without its
# reliance on tools stage0 may lack.
rebuild_stale_perl() {
	in_chroot <<-'EOF'
		set -e
		command -v perl >/dev/null || exit 0
		vl=$(perl -MConfig -e 'print $Config{vendorlib}')
		stale=()
		for f in /var/db/pkg/*/*/CONTENTS; do
			d=${f%/CONTENTS}; cpv=${d#/var/db/pkg/}
			[[ ${cpv} == dev-lang/perl-* ]] && continue
			grep -q '^obj /usr/lib/perl5/' "${f}" || continue
			grep -q "^obj ${vl}/" "${f}" && continue
			stale+=("=${cpv}")
		done
		(( ${#stale[@]} )) || exit 0
		echo "Rebuilding for $(perl -e 'print $^V'): ${stale[*]}"
		emerge --verbose --oneshot "${stale[@]}"
	EOF
}

build_system_root() {
	refresh_stage0
	stage3_config
	rebuild_stale_perl
	local into="--config-root=${STAGE3} --root=${STAGE3}"
	# USE=build: baselayout lays out the empty ROOT, with the merged-/usr links
	# (/bin -> usr/bin ...); without it the ROOT gets real /bin and /sbin.
	# gcc-config goes into "/" first: gcc's pkg_postinst runs it for the ROOT.
	in_chroot -c "emerge --verbose --oneshot --noreplace sys-devel/gcc-config && \
	              USE=build emerge ${into} --verbose --oneshot sys-apps/baselayout && \
	              emerge ${into} --verbose --update --deep --newuse @system"
}

# --- 7 ------------------------------------------------------------------------------
stage3_bind() {
	local s="${LFS}${STAGE3}" d
	mount_kernfs "${s}"
	for d in var/db/repos/yoicore var/cache/distfiles var/cache/binpkgs; do
		mkdir -p "${s}/${d}"
		mountpoint -q "${s}/${d}" || mount --bind "${LFS}/${d}" "${s}/${d}"
	done
	mkdir -p "${s}/etc/portage"
	cp -a "${LFS}/etc/portage/." "${s}/etc/portage/"
	rm -f "${s}/etc/portage/profile/package.provided"   # stage3 is complete on its own
	rm -f "${s}/etc/portage/package.use/00-bootstrap"   # bootstrap-only USE (cycles)
	rm -f "${s}/etc/portage/package.use/01-stage0"     # stage0-only USE
	rm -f "${s}/etc/portage/bashrc"                    # bashrc.stage3
	cp -L /etc/resolv.conf "${s}/etc/resolv.conf" 2>/dev/null || true
}

build_llvm() {
	refresh_stage0
	# A ROOT begun before baselayout got USE=build has real /bin and /sbin;
	# the profile masks split-usr.  No-op on a merged root.
	python3 "${YOI_TOP}/bootstrap/merge-usr.py" "${LFS}${STAGE3}"
	# gcc's pkg_postinst runs gcc-config from "/"; a stage3 built before stage0
	# had it lacks /etc/env.d/04gcc-*, so ld.so.conf misses libgcc_s.
	in_chroot -c "emerge --verbose --oneshot --noreplace sys-devel/gcc-config && \
	              CHOST=x86_64-pc-linux-gnu ROOT=${STAGE3}/ gcc-config 1 && \
	              PORTAGE_CONFIGROOT=/ ROOT=${STAGE3}/ env-update"
	stage3_bind
	# Without the bootstrap USE (stage3_bind drops it): rebuild what it changed
	# (python[build], util-linux[build], pam[-elogind]); the cycles it broke
	# are now satisfied by installed packages.
	CHROOT_DIR="${LFS}${STAGE3}" in_chroot -c \
		"emerge --verbose --update --deep --newuse @system && \
		 emerge --verbose --oneshot --noreplace ${LLVM_TOOLCHAIN[*]}"
	# Clang is now available: drop the GCC override; the profile's LLVM
	# toolchain becomes the default (GCC stays for package.bashrc exceptions).
	rm -f "${LFS}${STAGE3}/etc/portage/make.conf/00-bootstrap.conf"
	cat > "${LFS}${STAGE3}/etc/portage/make.conf/00-base.conf" <<-'EOF'
	DISTDIR="/var/cache/distfiles"
	PKGDIR="/var/cache/binpkgs"
	PORTAGE_TMPDIR="/var/tmp"
	PORT_LOGDIR="/var/log/portage"
	BINPKG_FORMAT="gpkg"
	BINPKG_COMPRESS="zstd"
	FEATURES="buildpkg clean-logs fail-clean split-log"
	EOF
	# emerge --info prints only the profile's info_vars (CC is not one of
	# them, chain 50409245817 step 19): ask Portage for the value itself.
	# shellcheck disable=SC2016  # expanded inside the chroot
	CHROOT_DIR="${LFS}${STAGE3}" in_chroot -c '[ "$(portageq envvar CC)" = clang ]'
	msg "stage3 compiler: $(CHROOT_DIR="${LFS}${STAGE3}" in_chroot -c 'portageq envvar CC CXX LD' 2>/dev/null | tr '\n' ' ')"
}

# --- 8 ------------------------------------------------------------------------------
rebuild_with_clang() {
	stage3_bind
	CHROOT_DIR="${LFS}${STAGE3}" in_chroot -c "emerge --verbose --emptytree @system"
}

# --- 9 ------------------------------------------------------------------------------
pack_stage3() {
	cleanup
	local date name
	date=$(date -u +%Y%m%d)
	name="stage3-yoicore-${date}.tar.zst"
	mkdir -p "${OUT}"
	# Client configuration replaces the bootstrap one (architecture §6.5, §8).
	local etc="${LFS}${STAGE3}/etc/portage"
	rm -f "${etc}/profile/packages"   # bootstrap_files: no key yet
	rm -f "${etc}/bashrc"              # bashrc.stage3
	rm -f "${etc}/make.conf/00-base.conf" "${etc}/make.conf/10-jobs.conf" \
	      "${etc}/make.conf/20-sandbox.conf" "${etc}/repos.conf/yoicore.conf"
	cp -a "${YOI_TOP}/config/client/etc/portage/." "${etc}/"
	# The ebuild repository was only bind-mounted during the build: ship a
	# snapshot, or make.profile points nowhere until the first sync.
	rm -rf "${LFS}${STAGE3}/var/db/repos/yoicore"
	cp -a "${YOI_TOP}/repo/yoicore" "${LFS}${STAGE3}/var/db/repos/yoicore"
	# Remove what must not ship: build logs, caches, temporary files.
	rm -rf "${LFS}${STAGE3}"/var/tmp/* "${LFS}${STAGE3}"/var/log/portage/* \
	       "${LFS}${STAGE3}"/var/cache/{distfiles,binpkgs}/*
	tar --create --numeric-owner --xattrs --xattrs-include='*.*' --acls \
	    --directory="${LFS}${STAGE3}" . | zstd -T0 -19 -q -o "${OUT}/${name}"
	(cd "${OUT}" && sha256sum "${name}" > "${name}.sha256")
	msg "stage3: ${OUT}/${name}"
}

# Before logged() kept "set -e" in phase functions, a failed "sandbox" phase
# could be stamped as done (chain 50409245817): redo it if sandbox is missing.
if stamp_done s3-sandbox && ! compgen -G "${LFS}/var/db/pkg/sys-apps/sandbox-*" >/dev/null; then
	warn "s3-sandbox is stamped but sys-apps/sandbox is not installed: redoing it"
	rm -f "${YOI_STAMPS}/s3-sandbox.done"
fi

phase copy-inputs copy_inputs
phase portage install_portage
phase configure configure_portage
phase fetch fetch_all
phase sandbox build_sandbox
phase system build_system_root
phase llvm build_llvm
if [[ ${YOI_EMPTYTREE:-0} == 1 ]]; then
	phase emptytree rebuild_with_clang
fi
phase pack pack_stage3
stamp_set stage3
