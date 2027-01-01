# Signing keys: what the maintainer does

yoiCore signs three things with one OpenPGP key (architecture §9):

| Subkey | Signs | Checked by |
|---|---|---|
| S-repo | the commit of the branch `recipes` | `emaint sync` |
| S-pkg | every binpkg | `emerge` (`FEATURES=binpkg-request-signature`) |
| S-iso | `SHA256SUMS` of the ISO and of the system image | the installer, users |

The **master key** only certifies the subkeys. It never goes online.
Nobody but the maintainer creates or holds it: the build machine receives the
secret **subkeys** only, and they can be revoked and replaced by the master key.

Until these steps are done, CI builds are unsigned test builds: the installer
checks only `SHA256SUMS`, and the systems it installs accept unsigned binpkgs
([publishing.md](publishing.md#signing)).

## 1. Create the key (once, on your own computer)

Needs `gpg` (GnuPG 2.2 or later) and a clone of this repository.
Use a computer you trust; ideally take it offline for this step.

```sh
cd yoicore-linux
pipeline/keys/init-keys.sh
```

gpg asks for a passphrase four times (master key and three subkeys); use the
same strong passphrase. The script writes `./yoicore-keys-<date>/`:

| File | What to do with it |
|---|---|
| `master-secret.asc` | copy to two offline media (USB sticks), then delete here (`shred -u`) |
| `revocation.asc` | keep with the master key, offline |
| `subkeys-secret.asc` | goes to the build machine (step 3) |
| `public.asc` | goes into the repository (step 2) |
| `fingerprints.txt` | public; goes into the repository (step 2) |

Check: `cat yoicore-keys-<date>/fingerprints.txt` lists `master`, `S-repo`,
`S-pkg`, `S-iso`.

## 2. Publish the public key in the repository

```sh
pipeline/keys/export-public.sh yoicore-keys-<date>/public.asc
cp yoicore-keys-<date>/fingerprints.txt pipeline/keys/fingerprints.txt
git add repo/yoicore/sec-keys/openpgp-keys-yoicore pipeline/keys/fingerprints.txt
git commit -m "keys: yoiCore public key"
git push
```

`sec-keys/openpgp-keys-yoicore` then installs the key in `@system`, and its
`pkg_postinst` builds Portage's verification keyring `/etc/yoi/gnupg`.

Check: `grep -c 'BEGIN PGP PUBLIC KEY' repo/yoicore/sec-keys/openpgp-keys-yoicore/files/*.asc` prints 1,
and `grep -c 'PRIVATE' ...` prints 0 (`export-public.sh` refuses secret keys).

## 3. Give the subkeys to the build machine (GitHub Actions)

In the repository on GitHub: Settings → Secrets and variables → Actions →
New repository secret, twice:

| Name | Value |
|---|---|
| `YOI_SUBKEYS` | the whole content of `subkeys-secret.asc` |
| `YOI_KEY_PASSPHRASE` | the passphrase |

The image chain (`.github/workflows/images.yml`) writes them to a private
temporary file, unlocks the subkeys in the builder's `/run` (tmpfs, never in a
checkpoint) with `pipeline/keys/ci-unlock.sh`, signs binpkgs and the ISO, and
deletes the files.

Check: the log `images.log` of the next image step contains
`signing with S-repo <fpr> S-pkg <fpr> S-iso <fpr>`, matching `fingerprints.txt`.

The recipes workflow (`.github/workflows/recipes.yml`) uses the same secrets.
Start it once by hand before the first signed ISO, and after replacing a subkey
(`gh workflow run recipes.yml -R knsumed/yoicore-linux`): a system installed
from a signed ISO refuses unsigned recipes. Check: GitHub shows the commit of
the branch `recipes`, and `git log -1 --format=%GK origin/recipes` prints the
S-repo key.

The binpkgs published before the key existed are signed once by
`.github/workflows/sign-binhost.yml` (input: the list of releases). **Run it
before the first signed ISO**: a system installed from a signed ISO refuses
unsigned binpkgs. Check: each job ends with `N binpkgs signed`; run again, it
prints 0 for files that builds did not replace.

Then delete `subkeys-secret.asc` from your computer, or keep it offline with
the master key.

## 4. Every year

The subkeys expire after one year: these on 2027-12-24. **Do it six months before**,
and publish `openpgp-keys-yoicore` the same day: a computer gets the new key with an
update, and refuses all updates when the old one expires first. The daily watch fails
from that day on. With the master key (offline):
extend them (`gpg --quick-set-expire <master> 1y <subkey>`), export the public
key again (step 2) and update the secret (step 3).
Use `export-public.sh` for step 2, never a file copied by hand, and never delete an
older `files/yoicore-*.asc`: it puts the signatures of all the years into one file.
With the new one alone, yoi refuses every package signed before the renewal.
If a subkey leaks: revoke it with the master key, create a new one, steps 2-3.
Installed systems do not know the new subkey, so they refuse the lists it signs, the
one that brings it included: their users must fetch it by hand (user guide,
Troubleshooting). A spare signing subkey, made now and published before it is needed,
would avoid that.

## Not tested yet

`ci-unlock.sh` and the verification keyring of `openpgp-keys-yoicore` were
tested with a throwaway key on the development machine (signature made without
a prompt, then `VALIDSIG` + `TRUST_ULTIMATE` against the keyring). So was the
signed recipes commit: `emaint sync` took it, and refused an unsigned one and
one signed by another key. `gpkg-sign` signed
a published binpkg and Portage refused it before and accepted it after. Signing
inside a real workflow, and installing signed binpkgs, are not tested yet.
