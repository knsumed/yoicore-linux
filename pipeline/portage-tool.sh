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
import os
if os.environ.get("YOI_DEPGRAPH_LIST"):
    # Write every package of the resolved graph (cpv::repo per line) before
    # emerge orders it: the merge list Portage prints stops at a dependency
    # cycle, the graph does not (tools/close_deps.py).
    import _emerge.actions as actions
    from _emerge.Package import Package
    _backtrack = actions.backtrack_depgraph
    def _dump(*args, **kwargs):
        # Written even when success is False: a cycle makes it False too, and
        # the caller decides from emerge's messages whether the graph counts.
        success, graph, favorites = _backtrack(*args, **kwargs)
        pkgs = sorted({f"{n.cpv}::{n.repo}" for n in graph._dynamic_config.digraph
                       if isinstance(n, Package) and n.operation == "merge"})
        with open(os.environ["YOI_DEPGRAPH_LIST"], "w") as f:
            f.writelines(p + "\n" for p in pkgs)
        return success, graph, favorites
    actions.backtrack_depgraph = _dump
runpy.run_path(sys.argv[0], run_name="__main__")
PY
