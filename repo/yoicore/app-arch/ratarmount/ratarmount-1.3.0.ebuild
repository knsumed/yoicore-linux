# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Random access to archived resources"
HOMEPAGE="https://github.com/mxmlnkn/ratarmount"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/mfusepy-3.0[${PYTHON_USEDEP}]
	>=dev-python/ratarmountcore-0.11.0[${PYTHON_USEDEP}]
"
