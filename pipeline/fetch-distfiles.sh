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

# --emptytree: everything the targets need, as for an empty ROOT, build tools
# included.  The host has no package.provided, so the graph has build-time
# cycles that stage0 breaks (xz-utils <-> elt-patches, ...): emerge refuses to
# order it, and "--fetchonly --emptytree" would stop there.  Downloading needs
# no order: take the whole resolved graph (pipeline/portage-tool.sh writes it
# to YOI_DEPGRAPH_LIST) and fetch it package by package.
work=$(mktemp -d)
trap 'rm -rf "${work}"' EXIT
export WORKDIR=${work}/emerge   # one Portage config for every emerge below
rc=0
YOI_DEPGRAPH_LIST=${work}/graph \
	"${top}/tests/portage/emerge.sh" --pretend --emptytree --nospinner "$@" \
	> "${work}/resolve.log" 2>&1 || rc=$?
if [[ ${rc} -ne 0 ]] && ! grep -q 'Error: circular dependencies' "${work}/resolve.log"; then
	cat "${work}/resolve.log" >&2
	echo "fetch-distfiles: cannot resolve $*" >&2
	exit 1
fi
[[ -s ${work}/graph ]] || { cat "${work}/resolve.log" >&2; echo "fetch-distfiles: empty graph" >&2; exit 1; }
echo "fetch-distfiles: $(wc -l < "${work}/graph") packages"
sed 's/::.*//; s/^/=/' "${work}/graph" | \
	xargs -n 100 "${top}/tests/portage/emerge.sh" --fetchonly --nodeps --oneshot --nospinner
