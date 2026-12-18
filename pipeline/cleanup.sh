#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Mandatory disk cleanup after a build batch (architecture §7.1).
#   - source archives: eclean-dist --deep   (always with --all; with --low only
#                                            when free space < YOI_MIN_FREE_GB)
#   - old binpkgs:     eclean-pkg --deep
#   - ccache:          cap to YOI_CCACHE_MAX (default 5G) and clean
#   - logs:            older than 7 days, except summary.log
#   - thin disk:       fstrim -av (needs discard=unmap on the qcow2)
# Build directories are already removed by Portage (no keepwork, fail-clean).
#
# Usage: pipeline/cleanup.sh [--all|--low]     (default: --all)
# Prints free space before and after; exit 0 even if a tool is missing
# (it is reported), so that a build run is never lost to the cleanup step.
set -uo pipefail

mode=${1:---all}
min_free_gb=${YOI_MIN_FREE_GB:-10}
tmp=${PORTAGE_TMPDIR:-/var/tmp}
logdir=${PORT_LOGDIR:-/var/log/portage}

free_gb() { df -BG --output=avail "${tmp}" | tail -1 | tr -dc '0-9'; }
run() {
	if command -v "$1" >/dev/null; then
		echo "+ $*"
		"$@" || echo "warning: '$*' failed ($?)" >&2
	else
		echo "warning: $1 not installed; skipped" >&2
	fi
}

before=$(free_gb)
echo "free before cleanup: ${before} GiB"

if [[ ${mode} == --all ]] || ((before < min_free_gb)); then
	run eclean-dist --deep --quiet
fi
run eclean-pkg --deep --quiet
if command -v ccache >/dev/null; then
	run ccache --max-size="${YOI_CCACHE_MAX:-5G}"
	run ccache --cleanup
fi
if [[ -d ${logdir} ]]; then
	find "${logdir}" -type f ! -name 'summary.log*' -mtime +7 -delete
fi
run fstrim -av

after=$(free_gb)
echo "free after cleanup: ${after} GiB (gained $((after - before)) GiB)"
