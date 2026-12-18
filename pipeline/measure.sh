#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Disk sampler for build runs (architecture §7.2).  Every INTERVAL seconds,
# appends one CSV line: epoch, used and available KiB of the filesystem that
# holds PORTAGE_TMPDIR, and the packages building at that moment (directory
# names under PORTAGE_TMPDIR/portage, separated by ';').
# Stops on SIGTERM/SIGINT (pipeline/build.sh does that at the end of a run).
#
# Usage: pipeline/measure.sh OUT.csv [INTERVAL]
set -euo pipefail
out=${1:?usage: measure.sh OUT.csv [INTERVAL]}
interval=${2:-10}
tmp=${PORTAGE_TMPDIR:-/var/tmp}

trap 'exit 0' TERM INT
[[ -s ${out} ]] || echo "epoch,used_kib,avail_kib,building" > "${out}"
while :; do
	read -r used avail < <(df -k --output=used,avail "${tmp}" | tail -1)
	building=""
	if [[ -d ${tmp}/portage ]]; then
		building=$(find "${tmp}/portage" -mindepth 2 -maxdepth 2 -type d \
			! -name '.*' -printf '%P\n' 2>/dev/null | sort | paste -sd';')
	fi
	echo "$(date +%s),${used},${avail},${building}" >> "${out}"
	sleep "${interval}" &
	wait $!
done
