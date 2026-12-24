#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Turn a plain copy of ::yoicore into a git checkout that Portage can sync
# (architecture §6.5, C66).  Portage clones only into an empty directory, and
# this tree cannot be empty: the profile is in it.  An empty commit is enough:
# the first sync removes the untracked files and checks out the fetched commit.
#
# Usage: pipeline/seed-recipes.sh DIR URI [BRANCH]     (default: recipes)
set -euo pipefail

dir=${1:?usage: seed-recipes.sh DIR URI [BRANCH]}
uri=${2:?usage: seed-recipes.sh DIR URI [BRANCH]}
branch=${3:-recipes}

git init -q --initial-branch="${branch}" "${dir}"
cd "${dir}"
git remote add -t "${branch}" origin "${uri}"
git -c user.name=yoiCore-linux -c user.email=maintainers@yoicore.invalid \
	commit -q --no-gpg-sign --allow-empty -m "Not synced yet: the files came with the system"
git update-ref "refs/remotes/origin/${branch}" HEAD
git branch -q --set-upstream-to="origin/${branch}"
