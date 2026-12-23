# Copyright 2026 yoiCore-linux contributors
# SPDX-License-Identifier: GPL-2.0-only
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from binhost_links import undeclared  # noqa: E402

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
RDEPEND: !media-libs/ocl
REQUIRES: x86_64: libOpenCL.so.1 libc.so.6 x86_32: libOther.so.1
"""


def test_only_the_undeclared_library_is_reported():
    assert undeclared(INDEX, {"sys-libs/glibc"}) == [
        ("app-misc/bad-100dpi", "libOpenCL.so.1", "media-libs/ocl")
    ]
