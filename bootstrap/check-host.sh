#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Check that the host can build the LFS stage0 (roadmap J0.3).
# Runs the book's version-check.sh (chapter 2) and fails on any ERROR line,
# then checks the extra tools the yoiCore bootstrap needs.
#
# On Debian stable:
#   apt-get install build-essential bison gawk m4 texinfo python3 wget xz-utils zstd
#   ln -sf bash /bin/sh     # LFS requires /bin/sh -> bash
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

work=$(mktemp -d)
trap 'rm -rf "${work}"' EXIT
cd "${work}"
out=$(bash "${YOI_LFS_DIR}/00-02-hostreqs.sh" 2>&1) || true
echo "${out}"

fail=0
if grep -q '^ERROR\|FATAL' <<< "${out}"; then
	warn "the host does not meet the LFS ${LFS_VERSION} requirements (see ERROR lines)"
	fail=1
fi
for tool in wget md5sum zstd tar chroot mountpoint; do
	command -v "${tool}" >/dev/null || { warn "missing tool: ${tool}"; fail=1; }
done
avail_kb=$(df -Pk "$(dirname "${LFS}")" | awk 'NR==2 {print $4}')
if (( avail_kb < 20 * 1024 * 1024 )); then
	warn "less than 20 GB free under $(dirname "${LFS}") (architecture §13)"
	fail=1
fi
(( fail == 0 )) && msg "host OK for the yoiCore bootstrap (LFS ${LFS_VERSION})"
exit "${fail}"
