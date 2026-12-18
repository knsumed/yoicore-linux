#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Reproducibility indicator (roadmap §3.4): build the same packages twice into
# two separate PKGDIRs, without ccache and without reusing binpkgs, then
# compare the images with tools/repro_check.py.  SOURCE_DATE_EPOCH is pinned
# so tools that honour it embed the same date.
#
# Usage: pipeline/repro-build.sh ATOM...      (on the build machine, as root)
# Output: work/repro/{a,b}/ and the comparison on stdout; exit status of
#         repro_check.py (0 identical, 1 different, 2 unpaired).
set -euo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
(($#)) || { echo "usage: repro-build.sh ATOM..." >&2; exit 1; }
work=${YOI_REPRO_DIR:-${here}/../work/repro}
rm -rf "${work}"
export SOURCE_DATE_EPOCH=${SOURCE_DATE_EPOCH:-$(date -u -d '2026-01-01' +%s)}
for run in a b; do
	mkdir -p "${work}/${run}"
	PKGDIR="${work}/${run}" FEATURES="-ccache -getbinpkg buildpkg -binpkg-multi-instance" \
		emerge --oneshot --usepkg=n --buildpkg "$@"
done
exec "${here}/../tools/repro_check.py" -v "${work}/a" "${work}/b"
