# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="A module with the CRC8 algorithm for Python"
HOMEPAGE="https://github.com/niccokunzmann/crc8"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"
