# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYPI_NO_NORMALIZE=1
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Py.test plugin for managing VCR.py cassettes"
HOMEPAGE="https://github.com/ktosiek/pytest-vcr"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/pytest-3.6.0[${PYTHON_USEDEP}]
	dev-python/vcrpy[${PYTHON_USEDEP}]
"
