# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
import sys
from pathlib import Path

import pytest

pytest.importorskip("portage.dep")
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from binhost_deps import unsatisfied  # noqa: E402

INDEX = """CPV: app-text/dtd-4.3-r2
SLOT: 4.3

CPV: dev-libs/lib-2.0
SLOT: 0/2
USE: ssl
IUSE: +ssl test

CPV: app-misc/good-1.0
RDEPEND: >=dev-libs/lib-1:0/2=[ssl,-test,gone(+)] || ( app-text/none app-text/dtd:4.3 ) !app-text/none

CPV: app-misc/bad-1.0
RDEPEND: app-text/dtd:4.5 dev-libs/lib[test] || ( app-text/none app-text/dtd:4.4 )
"""


def test_only_what_the_binhost_lacks_is_reported():
    assert set(unsatisfied(INDEX)) == {"app-text/dtd:4.5", "dev-libs/lib[test]", "app-text/none"}
