#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Build the signed rsync snapshot of ::yoicore (architecture §6, §9):
#   1. fresh copy of repo/yoicore without VCS files;
#   2. metadata/md5-cache with egencache (when Portage is available);
#   3. GLEP 74 Manifest tree with a signed top-level Manifest (gemato),
#      BLAKE2B + SHA512, TIMESTAMP entry.
# The result is what the rsync server exports; clients verify it with
# sync-rsync-verify-metamanifest = yes and the key of
# sec-keys/openpgp-keys-yoicore.
#
# Environment:
#   YOI_REPO_KEY  fingerprint of the S-repo subkey (required)
#   GNUPGHOME     keyring holding the S-repo secret subkey
#   PORTAGE_SRC   optional Portage checkout for egencache (else: egencache in
#                 PATH); YOI_BASH as for pipeline/portage-tool.sh
#   GEMATO        gemato command (default: gemato)
#   JOBS          parallel jobs (default: nproc)
#
# Usage: pipeline/snapshot.sh [OUTDIR]     (default: work/snapshot/yoicore)
# Check: gemato verify --no-refresh-keys -K public.asc OUTDIR  (test plan U-SNAP-1)
set -euo pipefail

top=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
src=${top}/repo/yoicore
out=${1:-${top}/work/snapshot/yoicore}
: "${YOI_REPO_KEY:?set YOI_REPO_KEY to the S-repo subkey fingerprint}"
GEMATO=${GEMATO:-gemato}
JOBS=${JOBS:-$(nproc)}

rm -rf "${out}.new"
mkdir -p "$(dirname "${out}")"
cp -a "${src}" "${out}.new"
find "${out}.new" -name '.git*' -prune -exec rm -rf {} +
# Signed manifests from a previous run would be stale.
find "${out}.new" -name 'Manifest.gz' -delete
rm -f "${out}.new/Manifest" "${out}.new/metadata/timestamp.chk"

egencache=()
if [[ -n ${PORTAGE_SRC:-} ]]; then
	egencache=("${top}/pipeline/portage-tool.sh" egencache)
elif command -v egencache >/dev/null; then
	egencache=(egencache)
fi
if ((${#egencache[@]})); then
	"${egencache[@]}" --repo=yoicore --update --jobs="${JOBS}" --update-use-local-desc \
		--repositories-configuration="$(printf '[DEFAULT]\nmain-repo = yoicore\n[yoicore]\nlocation = %s\n' "${out}.new")"
else
	echo "warning: no egencache; snapshot without metadata/md5-cache (clients regenerate it, slowly)" >&2
fi
date -u '+%a, %d %b %Y %H:%M:%S +0000' > "${out}.new/metadata/timestamp.chk"

"${GEMATO}" create --profile ebuild --hashes "BLAKE2B SHA512" --timestamp \
	--sign --openpgp-id "${YOI_REPO_KEY}" --jobs "${JOBS}" "${out}.new"

# Swap atomically enough for a single rsync daemon: readers see old or new.
rm -rf "${out}.old"
[[ -d ${out} ]] && mv "${out}" "${out}.old"
mv "${out}.new" "${out}"
rm -rf "${out}.old"
echo "snapshot: ${out}"
