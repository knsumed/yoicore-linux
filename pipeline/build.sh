#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# One measured build run on the build machine (architecture §7, roadmap §3):
#   1. start pipeline/measure.sh (disk samples every 10 s);
#   2. emerge --buildpkg ATOMS (sandboxed by FEATURES; ccache and binpkg
#      signing come from make.conf, see config/build/);
#   3. stop sampling, run pipeline/cleanup.sh;
#   4. write the per-package report with pipeline/measure_report.py.
#
# Usage: pipeline/build.sh [--run NAME] [--no-cleanup] ATOM... [-- EMERGE_OPTS...]
#   e.g. pipeline/build.sh --run pilot sys-libs/zlib app-arch/xz-utils -- --oneshot
# Output: measure/NAME.csv (samples), measure/NAME-packages.csv,
#         measure/NAME-packages.md (rows for roadmap §3.2).
# Exit status: the one of emerge.
set -uo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
run="build-$(date -u +%Y%m%dT%H%M%SZ)"
cleanup=1
atoms=() opts=()
while (($#)); do
	case $1 in
		--run) run=$2; shift 2 ;;
		--no-cleanup) cleanup=0; shift ;;
		--) shift; opts=("$@"); break ;;
		*) atoms+=("$1"); shift ;;
	esac
done
((${#atoms[@]})) || { echo "usage: build.sh [--run NAME] ATOM... [-- EMERGE_OPTS]" >&2; exit 1; }

mdir=${YOI_MEASURE_DIR:-${here}/../measure}
mkdir -p "${mdir}"
start=$(date +%s)
"${here}/measure.sh" "${mdir}/${run}.csv" "${YOI_MEASURE_INTERVAL:-10}" &
sampler=$!

emerge --verbose --buildpkg "${opts[@]}" "${atoms[@]}"
rc=$?

kill "${sampler}" 2>/dev/null
wait "${sampler}" 2>/dev/null
end=$(date +%s)
((cleanup)) && "${here}/cleanup.sh" --low

python3 "${here}/measure_report.py" \
	--emerge-log "${EMERGE_LOG:-/var/log/emerge.log}" \
	--samples "${mdir}/${run}.csv" --since "${start}" --until "${end}" \
	--pkgdir "${PKGDIR:-/var/cache/binpkgs}" --vdb "${ROOT:-/}var/db/pkg" \
	--csv "${mdir}/${run}-packages.csv" --markdown "${mdir}/${run}-packages.md"
echo "run ${run}: emerge exit ${rc}; report in ${mdir}/${run}-packages.md"
exit "${rc}"
