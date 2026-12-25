# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="A py.test fixture for benchmarking code"
HOMEPAGE="https://pypi.org/project/pytest-benchmark/"

LICENSE="BSD-2"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/py-cpuinfo2-10.1[${PYTHON_USEDEP}]
	>=dev-python/pytest-8.1[${PYTHON_USEDEP}]
"
