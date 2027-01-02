#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Print the package lists of the binhost, one after the other.
set -euo pipefail
top=$(cd "$(dirname "$0")/../.." && pwd)
tmp=$(mktemp)
trap 'rm -f "${tmp}"' EXIT
sed -n 's/^sync-uri = //p' "${top}/config/client/etc/portage/binrepos.conf/yoicore.conf" | while read -r uri; do
	# A list is missing for some seconds while it is replaced.
	for i in 1 2 3 4 5 fail; do
		[[ ${i} != fail ]] || { echo "no package list at ${uri}" >&2; exit 1; }
		! curl -fsSL --retry 3 -o "${tmp}" "${uri}/Packages" || break
		sleep 20
	done
	cat "${tmp}"
	printf '\n\n'
done
