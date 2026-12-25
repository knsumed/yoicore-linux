# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Efficient sample rate conversion in python"
HOMEPAGE="https://github.com/bmcfee/resampy"

LICENSE="ISC"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/numba-0.53[${PYTHON_USEDEP}]
	>=dev-python/numpy-1.17[${PYTHON_USEDEP}]
"
