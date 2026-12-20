#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Publish a boot-tested ISO (architecture C54): the ISO goes to a Cloudflare R2
# bucket (public, free downloads), the download page (site/index.html.in) to
# Cloudflare Pages.  Older ISOs are removed from the bucket (free tier: 10 GB).
#
# Usage: pipeline/publish-iso.sh OUTDIR
#   OUTDIR holds yoicore-<date>-x86_64.iso and SHA256SUMS (pipeline/make-iso.sh).
# Environment (GitHub secrets and variables, docs/publishing.md):
#   CLOUDFLARE_ACCOUNT_ID, CLOUDFLARE_API_TOKEN (Pages: Edit)
#   R2_ACCESS_KEY_ID, R2_SECRET_ACCESS_KEY (R2 token: Object Read & Write)
#   R2_BUCKET        bucket name (default yoicore-iso)
#   R2_PUBLIC_URL    public URL of the bucket, e.g. https://pub-xxxx.r2.dev
#   PAGES_PROJECT    Pages project (default yoicore)
#   YOI_PUBLISH_DRY  1: only build the page into work/site (no network)
# Check: the page lists the ISO's sha256; `curl -sI "$R2_PUBLIC_URL/<iso>"` gives 200.
set -euo pipefail

top=$(cd "$(dirname "$0")/.." && pwd)
die() { printf 'publish-iso: %s\n' "$*" >&2; exit 1; }
msg() { printf '\033[1;37m>>>\033[0m %s\n' "$*"; }

out=${1:?usage: $0 OUTDIR}
iso=$(find "${out}" -maxdepth 1 -name 'yoicore-*-x86_64.iso' | sort | tail -1)
[[ -n ${iso} ]] || die "no ISO in ${out}"
name=${iso##*/}
date=${name#yoicore-} date=${date%%-*}
[[ -f ${out}/SHA256SUMS ]] || die "no SHA256SUMS in ${out}"
sha=$(sha256sum "${iso}" | cut -d' ' -f1)
grep -q "^${sha}  ${name}\$" "${out}/SHA256SUMS" || die "SHA256SUMS does not match ${name}"

bucket=${R2_BUCKET:-yoicore-iso} project=${PAGES_PROJECT:-yoicore}
dry=${YOI_PUBLISH_DRY:-0}
if [[ ${dry} != 1 ]]; then
	for v in CLOUDFLARE_ACCOUNT_ID CLOUDFLARE_API_TOKEN R2_ACCESS_KEY_ID R2_SECRET_ACCESS_KEY R2_PUBLIC_URL; do
		[[ -n ${!v:-} ]] || die "${v} is not set (docs/publishing.md)"
	done
fi
base=${R2_PUBLIC_URL:-https://example.invalid}
base=${base%/}

# --- the page ---------------------------------------------------------------------
site=${top}/work/site
rm -rf "${site}"
mkdir -p "${site}"
size=$(stat -c %s "${iso}")
human=$(awk -v b="${size}" 'BEGIN { printf "%.2f GB", b / 1e9 }')
if [[ -f ${out}/SHA256SUMS.asc ]]; then
	cp "${out}/SHA256SUMS.asc" "${site}/"
	sig=' · signature: <a href="SHA256SUMS.asc">SHA256SUMS.asc</a>'
	status=''
else
	sig=''
	status='<section class="card warn"><h2>Test build</h2><p>This ISO is not signed yet: it boots, but its installer refuses to install an unsigned system. Signed builds follow once the maintainer key exists.</p></section>'
fi
cp "${out}/SHA256SUMS" "${site}/"
cp "${top}/branding/yoi-logo-transparent.png" "${site}/yoi-logo.png"
# Values are file names, digits and hex, plus the fixed HTML above: no escaping needed.
sed -e "s|@DATE@|${date}|g" -e "s|@ISO_NAME@|${name}|g" -e "s|@ISO_URL@|${base}/${name}|g" \
	-e "s|@ISO_SIZE@|${human}|g" -e "s|@ISO_SHA256@|${sha}|g" -e "s|@SUMS_SIG@|${sig}|g" \
	-e "s|@STATUS@|${status}|g" -e "s|@BUILT@|$(date -u -r "${iso}" '+%Y-%m-%d %H:%M UTC')|g" \
	"${top}/site/index.html.in" > "${site}/index.html"
! grep -q '@[A-Z_]*@' "${site}/index.html" || die "unfilled placeholder in the page"
msg "page: ${site}/index.html"
[[ ${dry} == 1 ]] && exit 0

# --- the ISO to R2 (S3 API, multipart) ----------------------------------------------------
command -v aws >/dev/null || die "missing aws (AWS CLI v2)"
export AWS_ACCESS_KEY_ID=${R2_ACCESS_KEY_ID} AWS_SECRET_ACCESS_KEY=${R2_SECRET_ACCESS_KEY}
export AWS_DEFAULT_REGION=auto AWS_REQUEST_CHECKSUM_CALCULATION=when_required \
	AWS_RESPONSE_CHECKSUM_VALIDATION=when_required
s3=(aws s3 --endpoint-url "https://${CLOUDFLARE_ACCOUNT_ID}.r2.cloudflarestorage.com")
msg "upload ${name} (${human}) to r2://${bucket}"
"${s3[@]}" cp "${iso}" "s3://${bucket}/${name}" --only-show-errors
"${s3[@]}" cp "${out}/SHA256SUMS" "s3://${bucket}/SHA256SUMS-${date}" --only-show-errors
# Keep only this ISO (free tier: 10 GB of storage).
"${s3[@]}" ls "s3://${bucket}/" | awk '{print $4}' | while read -r key; do
	case ${key} in
	"${name}" | "SHA256SUMS-${date}" | "") ;;
	yoicore-*-x86_64.iso | SHA256SUMS-*) "${s3[@]}" rm "s3://${bucket}/${key}" --only-show-errors ;;
	esac
done
code=$(curl -s -o /dev/null -w '%{http_code}' -I "${base}/${name}")
[[ ${code} == 200 ]] || die "public URL ${base}/${name} answers ${code}"

# --- the page to Pages ----------------------------------------------------------------
command -v npx >/dev/null || die "missing npx (Node.js)"
npx --yes wrangler@4 pages project create "${project}" --production-branch main >/dev/null 2>&1 || true
npx --yes wrangler@4 pages deploy "${site}" --project-name "${project}" --branch main --commit-dirty=true
msg "published: https://${project}.pages.dev (ISO: ${base}/${name})"
