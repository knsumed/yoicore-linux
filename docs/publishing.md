# Publishing the ISO (Cloudflare R2 + Pages)

Architecture C54. The image chain (`.github/workflows/images.yml`) publishes an
ISO only when it booted in BIOS and UEFI and is at most 3 GB. The ISO itself
goes to an R2 bucket, and the download page (`site/index.html.in`) goes to
Cloudflare Pages (`pipeline/publish-iso.sh`). Until the secrets below exist,
the step prints "ISO not published" and does nothing.

Both services stay within the free tier: R2 has 10 GB of storage, free
downloads and no egress fees, and the script keeps only the latest ISO.
Pages is free for static sites.

## One-time setup (Cloudflare dashboard)

1. **Bucket.** Go to R2 Object Storage, then Create bucket. Name it
   `yoicore-iso` (no location hint needed).
2. **Public access.** Open the bucket, then Settings, then Public access.
   Enable the `r2.dev` subdomain, or connect a custom domain. Copy the public
   URL, for example `https://pub-xxxxxxxx.r2.dev`.
3. **R2 token.** Go to R2, then Manage API tokens, then Create API token.
   Give it Object Read & Write permission, applied to `yoicore-iso` only.
   Copy its Access Key ID and Secret Access Key.
4. **API token for Pages.** Go to My Profile, then API Tokens, then Create
   Token, then Custom token. Give it the permission Account ·
   Cloudflare Pages · Edit, for your account.
5. **Account ID.** It is shown on the right of the Workers & Pages overview.

## GitHub settings (repository, then Settings, then Secrets and variables, then Actions)

Secrets:

| Name | Value |
|---|---|
| `CLOUDFLARE_ACCOUNT_ID` | step 5 |
| `CLOUDFLARE_API_TOKEN` | step 4 |
| `R2_ACCESS_KEY_ID` | step 3 |
| `R2_SECRET_ACCESS_KEY` | step 3 |

Variables:

| Name | Value |
|---|---|
| `R2_PUBLIC_URL` | step 2, no trailing slash |
| `R2_BUCKET` | `yoicore-iso` (default if unset) |
| `PAGES_PROJECT` | `yoicore` (default if unset): the site is `https://yoicore.pages.dev` |

## Check

- The next image chain step that makes an ISO logs `published: https://<project>.pages.dev`.
- `curl -sI <R2_PUBLIC_URL>/yoicore-<date>-x86_64.iso` answers `200`.
- The SHA-256 on the page equals the one in the step's logs.
- To try the page locally, without any network access, run
  `YOI_PUBLISH_DRY=1 pipeline/publish-iso.sh work/iso-out`, then open
  `work/site/index.html`.
