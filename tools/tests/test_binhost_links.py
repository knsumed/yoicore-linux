# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from binhost_links import brought, undeclared  # noqa: E402

INDEX = """CPV: sys-libs/glibc-2.43
PROVIDES: x86_64: libc.so.6

CPV: media-libs/ocl-2025.07-r1
PROVIDES: x86_64: libOpenCL.so.1

CPV: virtual/opencl-3-r6
RDEPEND: >=media-libs/ocl-2023.02.06[abi_x86_64(-)]

CPV: app-misc/good-1.0
RDEPEND: virtual/opencl:0=
REQUIRES: x86_64: libOpenCL.so.1 libc.so.6

CPV: app-misc/bad-100dpi-1.0
RDEPEND: !media-libs/ocl !<=media-libs/ocl-2020
REQUIRES: x86_64: libOpenCL.so.1 libc.so.6 x86_32: libOther.so.1
"""


def test_only_the_undeclared_library_is_reported():
    assert undeclared(INDEX, {"sys-libs/glibc"}) == [
        ("app-misc/bad-100dpi", "libOpenCL.so.1", "media-libs/ocl")
    ]


def test_an_any_of_group_brings_its_first_published_alternative():
    index = INDEX + """
CPV: sys-libs/terminal-1.0
RDEPEND: || ( app-misc/none:0/1 app-misc/plain:0/5 ( media-libs/ocl app-misc/plain ) )

CPV: app-misc/plain-1.0

CPV: app-misc/indirect-1.0
RDEPEND: sys-libs/terminal
REQUIRES: x86_64: libOpenCL.so.1

CPV: app-misc/direct-1.0
RDEPEND: || ( app-misc/plain media-libs/ocl )
REQUIRES: x86_64: libOpenCL.so.1
"""
    assert [line[0] for line in undeclared(index, {"sys-libs/glibc"})] == ["app-misc/bad-100dpi", "app-misc/indirect"]


def test_a_soname_nobody_provides_any_more():
    index = INDEX + """
CPV: app-misc/stale-1.0
REQUIRES: x86_64: libgone.so.1 libdevel.so
"""
    assert ("app-misc/stale", "libgone.so.1", "-") in undeclared(index, {"sys-libs/glibc"})
    assert not [line for line in undeclared(index, {"sys-libs/glibc"}) if "libdevel.so" in line]


def test_a_subslot_is_no_package():
    index = """CPV: dev-libs/lib-1.0
PROVIDES: x86_64: libx.so.6

CPV: app-misc/user-1.0
RDEPEND: || ( dev-libs/lib:0/6 dev-libs/lib:0/5 )
REQUIRES: x86_64: libx.so.6
"""
    assert undeclared(index, set()) == []
    assert brought("|| ( dev-libs/lib:0/6 dev-libs/lib:0/5 )", {"dev-libs/lib"}) == {"dev-libs/lib"}


def test_the_development_link_comes_with_the_library():
    index = """CPV: media-libs/lib-1.0
PROVIDES: x86_64: libx.so.6

CPV: dev-java/bundler-1.0
PROVIDES: x86_64: libx.so

CPV: dev-java/declared-1.0
RDEPEND: media-libs/lib
REQUIRES: x86_64: libx.so

CPV: dev-java/undeclared-1.0
REQUIRES: x86_64: libx.so
"""
    assert undeclared(index, set()) == [("dev-java/undeclared", "libx.so", "dev-java/bundler")]
