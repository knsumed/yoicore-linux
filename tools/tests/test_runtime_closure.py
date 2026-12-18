# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
import runtime_closure as rc  # noqa: E402


def test_merge_list_from_log():
    log = ("[ebuild  N     ] app-arch/xz-utils-5.8.1-r1:0/0::yoicore  USE=\"nls\"\n"
           "[nomerge       ]  sys-apps/coreutils-9.12::yoicore  USE=\"acl\"\n")
    assert rc.merge_list(log) == ["app-arch/xz-utils-5.8.1-r1", "sys-apps/coreutils-9.12"]


def test_graph_list(tmp_path):
    # close_deps / portage-tool.sh YOI_DEPGRAPH_LIST format: cpv::repo per line
    g = tmp_path / "graph"
    g.write_text("app-arch/lzip-1.25::yoicore\nvirtual/dist-kernel-6.18.68::yoicore\n\n")
    assert rc.graph_list(g) == ["app-arch/lzip-1.25", "virtual/dist-kernel-6.18.68"]
