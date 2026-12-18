#!/usr/bin/env bash
# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
#
# Run a program of an uninstalled Portage checkout (emerge, egencache, ebuild,
# ...) with a bash >= 5.3, which current Portage requires.  Used on build
# hosts whose own bash is older (pipeline/host-bash.sh builds one).
#
# Environment: PORTAGE_SRC (required), YOI_BASH (default: bash in PATH)
# Usage: pipeline/portage-tool.sh PROGRAM [ARGS...]
set -euo pipefail
: "${PORTAGE_SRC:?set PORTAGE_SRC to a Portage checkout}"
prog=${1:?usage: portage-tool.sh PROGRAM [ARGS...]}
shift
YOI_BASH=${YOI_BASH:-$(command -v bash)}
[[ -x ${PORTAGE_SRC}/bin/${prog} ]] || { echo "no ${prog} in ${PORTAGE_SRC}/bin" >&2; exit 1; }

exec env PATH="$(dirname "${YOI_BASH}"):${PATH}" python3 - "${PORTAGE_SRC}" "${YOI_BASH}" "${prog}" "$@" <<'PY'
import runpy, sys
src, bash, prog = sys.argv[1:4]
sys.path.insert(0, f"{src}/lib")
import portage.const as const
const.BASH_BINARY = bash
sys.argv = [f"{src}/bin/{prog}", *sys.argv[4:]]
runpy.run_path(sys.argv[0], run_name="__main__")
PY
