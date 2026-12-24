#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Publish ::yoicore for installed systems (architecture §6.5, C66): the
# content of repo/yoicore at HEAD plus metadata/md5-cache, as the root of the
# git branch that config/client/etc/portage/repos.conf syncs from.
# The branch always holds one commit, replaced by a force-push: its history
# is that of the source repository, and clients only ever fetch one commit.
# The cache of the previous commit is reused, so only what changed is computed.
# The commit is made in this repository's object store, without touching its
# branches, index or files, so REMOTE can be one of its remotes.
#
# Environment:
#   YOI_REPO_KEY  fingerprint of the S-repo subkey; unset = unsigned commit
#   PORTAGE_SRC   optional Portage checkout for egencache (else: egencache in
#                 PATH); YOI_BASH as for pipeline/portage-tool.sh
#   JOBS          parallel jobs (default: nproc)
#
# Usage: pipeline/publish-recipes.sh REMOTE [BRANCH]     (default: recipes)
set -euo pipefail

top=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
remote=${1:?usage: publish-recipes.sh REMOTE [BRANCH]}
branch=${2:-recipes}
source=$(git -C "${top}" rev-parse HEAD)

work=$(mktemp -d)
trap 'rm -rf "${work}"' EXIT
tree=${work}/tree
mkdir "${tree}" "${work}/dep"
GIT_DIR=$(git -C "${top}" rev-parse --absolute-git-dir)
export GIT_DIR GIT_WORK_TREE=${tree} GIT_INDEX_FILE=${work}/index
cd "${tree}"
git archive "${source}:repo/yoicore" | tar -x
previous=
if [[ -n $(git ls-remote "${remote}" "refs/heads/${branch}") ]]; then
	git fetch -q --depth 1 "${remote}" "refs/heads/${branch}"
	previous=$(git rev-parse 'FETCH_HEAD^{tree}')
	git archive FETCH_HEAD metadata/md5-cache | tar -x
fi

egencache=(egencache)
[[ -z ${PORTAGE_SRC:-} ]] || egencache=("${top}/pipeline/portage-tool.sh" egencache)
# The user's own name: no "portage" user is needed on the build machine.
PORTAGE_USERNAME=$(id -un) PORTAGE_GRPNAME=$(id -gn) \
	"${egencache[@]}" --repo=yoicore --update --update-use-local-desc \
	--jobs="${JOBS:-$(nproc)}" --cache-dir="${work}/dep" \
	--repositories-configuration="$(printf '[DEFAULT]\nmain-repo = yoicore\n[yoicore]\nlocation = %s\n' "${tree}")"
# Without its cache every emerge of a client would read each recipe.
ebuilds=$(find . -mindepth 3 -maxdepth 3 -name '*.ebuild' | wc -l)
cached=$(find metadata/md5-cache -mindepth 2 -type f | wc -l)
((ebuilds > 0 && ebuilds == cached)) || { echo "${ebuilds} ebuilds, ${cached} cache entries" >&2; exit 1; }

git add --all --force
new=$(git write-tree)
# The same recipes are published again when the key did not sign them yet:
# systems from a signed ISO refuse a commit without its signature.
if [[ ${new} == "${previous}" ]] &&
	[[ -z ${YOI_REPO_KEY:-} || $(git log -1 --format=%GF FETCH_HEAD) == "${YOI_REPO_KEY}" ]]; then
	echo "recipes: nothing changed (${ebuilds} ebuilds)"
	exit 0
fi
sign=(--no-gpg-sign)
[[ -z ${YOI_REPO_KEY:-} ]] || sign=(--gpg-sign="${YOI_REPO_KEY}!")
commit=$(git -c user.name=yoiCore-linux -c user.email=maintainers@yoicore.invalid \
	-c gpg.format=openpgp -c gpg.program=gpg \
	commit-tree "${sign[@]}" -m "::yoicore at ${source}" "${new}")
git push -q --force "${remote}" "${commit}:refs/heads/${branch}"
echo "recipes: published ${source} (${ebuilds} ebuilds) to ${branch}"
