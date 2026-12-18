#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Download the source archives needed by a set of targets, on the HOST, into
# a DISTDIR shared with the build chroot (architecture §4: "downloads happen
# on the host; builds happen in the chroot").  Portage itself does the
# download and checks every file against the signed Manifests.
#
# Usage:
#   DISTDIR=/mnt/lfs/var/cache/distfiles pipeline/fetch-distfiles.sh @system
#
# Needs: PORTAGE_SRC (a Portage checkout) and bash >= 5.3 as YOI_BASH
# (pipeline/host-bash.sh builds one if the host's bash is older).
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
top=$(cd "${here}/.." && pwd)

: "${DISTDIR:?set DISTDIR}"
[[ $# -gt 0 ]] || { echo "usage: DISTDIR=... $0 TARGET..." >&2; exit 1; }
mkdir -p "${DISTDIR}"
export DISTDIR

# --emptytree: fetch everything the targets need, as for an empty ROOT.
exec "${top}/tests/portage/emerge.sh" --fetchonly --emptytree --nospinner "$@"
