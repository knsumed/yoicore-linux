#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Run a real, uninstalled Portage against repo/yoicore without touching the
# host's /etc/portage.  Used to validate the repository and the profile on
# any Linux host (test plan S-5, S-6).
#
# Environment:
#   PORTAGE_SRC  path to a git checkout of Portage (required)
#   YOI_BASH     bash >= 5.3 (current Portage requires it); default: bash
#   WORKDIR      scratch directory (default: mktemp -d)
#   DISTDIR      where source archives go (default: $WORKDIR/distfiles); used by
#                pipeline/fetch-distfiles.sh to download on the host (architecture §4)
#
# Usage: tests/portage/emerge.sh [emerge arguments...]
#   e.g. tests/portage/emerge.sh --pretend --oneshot sys-libs/zlib
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
top=$(cd "${here}/../.." && pwd)
: "${PORTAGE_SRC:?set PORTAGE_SRC to a Portage git checkout}"
YOI_BASH=${YOI_BASH:-$(command -v bash)}
WORKDIR=${WORKDIR:-$(mktemp -d)}

cfg=${WORKDIR}/cfg
mkdir -p "${cfg}/etc/portage" "${WORKDIR}/tmp"
ln -sfn "${top}/repo/yoicore/profiles/yoicore/amd64" "${cfg}/etc/portage/make.profile"
cat > "${cfg}/etc/portage/make.conf" <<CONF
FEATURES="-sandbox -usersandbox -userpriv -userfetch -ipc-sandbox -network-sandbox -pid-sandbox"
PORTAGE_TMPDIR="${WORKDIR}/tmp"
DISTDIR="${DISTDIR:-${WORKDIR}/distfiles}"
PKGDIR="${WORKDIR}/packages"
BINPKG_COMPRESS="gzip"
CONF

# Package sets (@system, @world, @selected) and repository sets (@yoicore-*).
if [[ -f ${PORTAGE_SRC}/cnf/sets/portage.conf ]]; then
	cp "${PORTAGE_SRC}/cnf/sets/portage.conf" "${cfg}/etc/portage/sets.conf"
fi

# Only ::yoicore: PORTAGE_REPOSITORIES replaces every repos.conf, including
# the defaults shipped in an uninstalled Portage checkout.
PORTAGE_REPOSITORIES=$(printf '[DEFAULT]\nmain-repo = yoicore\n[yoicore]\nlocation = %s\n' \
	"${top}/repo/yoicore")
export PORTAGE_REPOSITORIES

wrapper=${WORKDIR}/emerge-wrap.py
cat > "${wrapper}" <<PY
import runpy, sys
sys.path.insert(0, "${PORTAGE_SRC}/lib")
import portage.const as const
const.BASH_BINARY = "${YOI_BASH}"
sys.argv[0] = "${PORTAGE_SRC}/bin/emerge"
runpy.run_path("${PORTAGE_SRC}/bin/emerge", run_name="__main__")
PY

cd "${WORKDIR}"
PATH="$(dirname "${YOI_BASH}"):${PATH}" \
PORTAGE_USERNAME=$(id -un) PORTAGE_GRPNAME=$(id -gn) \
	exec python3 "${wrapper}" --config-root="${cfg}" "$@"
