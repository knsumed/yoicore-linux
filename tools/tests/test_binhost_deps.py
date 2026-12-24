# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
import sys
from pathlib import Path

import pytest

pytest.importorskip("portage.dep")
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from binhost_deps import other_use, unsatisfied  # noqa: E402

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


def test_packages_built_with_other_flags_than_the_profile(tmp_path):
    profile = tmp_path / "profiles/yoicore/amd64"
    profile.mkdir(parents=True)
    (tmp_path / "metadata").mkdir()
    (tmp_path / "metadata/layout.conf").write_text("masters =\n")
    (tmp_path / "profiles/repo_name").write_text("test\n")
    (tmp_path / "profiles/arch.list").write_text("amd64\n")
    (profile / "eapi").write_text("8\n")
    (profile / "make.defaults").write_text('ARCH="amd64"\nACCEPT_KEYWORDS="amd64"\nUSE="nls"\n')
    (profile / "package.use").write_text("app-misc/stale vala -doc\n")
    index = "\n\n".join(
        f"CPV: app-misc/{name}-1.0\nKEYWORDS: amd64\nIUSE: +doc nls vala\nUSE: amd64 {use}"
        for name, use in (("good", "doc nls"), ("stale", "doc nls"))
    )
    assert other_use(index, tmp_path) == {"app-misc/stale-1.0": ["+vala", "-doc"]}
