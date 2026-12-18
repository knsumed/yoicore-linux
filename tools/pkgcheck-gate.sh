#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Roadmap gate J2.3 (architecture §16, C32): pkgcheck over ::yoicore must
# report no error, except two classes that come from ::yoicore being a curated
# subset of Gentoo and are only counted:
#   NonsolvableDepsInStable      USE-conditional deps on packages not imported
#   PkgMetadataXmlInvalidPkgRef  metadata.xml <pkg> refs to packages not imported
# Needs pkgcheck (and bash >= 5.3 in PATH, else EAPI 9 ebuilds are reported as
# InvalidEapi).  Usage: tools/pkgcheck-gate.sh [REPO] [OUT]
set -euo pipefail

repo=${1:-repo/yoicore}
out=${2:-work/pkgcheck.txt}
counted='^(NonsolvableDepsInStable|PkgMetadataXmlInvalidPkgRef)$'

command -v pkgcheck >/dev/null || { echo "pkgcheck not installed" >&2; exit 2; }
mkdir -p "$(dirname "${out}")"
pkgcheck scan -R FormatReporter \
	--format '{level} {name} {category}/{package} {desc}' "${repo}" > "${out}" || true

echo "pkgcheck results by level:"
awk '{print $1}' "${out}" | sort | uniq -c
echo "counted error classes (C32):"
awk '$1=="error"{print $2}' "${out}" | grep -E "${counted}" | sort | uniq -c || true
blocking=$(awk '$1=="error"' "${out}" | awk '{print $2}' | grep -cvE "${counted}" || true)
if ((blocking)); then
	echo "J2.3 FAIL: ${blocking} blocking error(s):"
	awk '$1=="error"' "${out}" | grep -vE "^error (NonsolvableDepsInStable|PkgMetadataXmlInvalidPkgRef) "
	exit 1
fi
echo "J2.3 PASS: 0 blocking errors (full report: ${out})"
