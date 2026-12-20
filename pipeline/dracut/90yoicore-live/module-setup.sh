#!/bin/bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# dracut module of the live ISO (pipeline/make-iso.sh, architecture C54): the
# live-only settings (autologin, installer start, no root password, hostname)
# ride in the initramfs and are copied over the booted root before it starts,
# so the squashfs stays exactly the system the installer unpacks.
# YOICORE_LIVE_OVERLAY names the directory to copy.

# shellcheck disable=SC2154 # initdir, moddir: set by dracut
check() { return 255; } # only with --add yoicore-live

depends() { echo dmsquash-live; }

install() {
	[[ -d ${YOICORE_LIVE_OVERLAY:-} ]] || { derror "YOICORE_LIVE_OVERLAY is not a directory"; return 1; }
	inst_multiple cp
	mkdir -p "${initdir}/yoicore-live"
	cp -a "${YOICORE_LIVE_OVERLAY}/." "${initdir}/yoicore-live/"
	inst_hook pre-pivot 50 "${moddir}/yoicore-live.sh"
}
