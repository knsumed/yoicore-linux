# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=hatchling
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="A tool to lint Cython files"
HOMEPAGE="https://github.com/MarcoGorelli/cython-lint"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/cython-0.29.32[${PYTHON_USEDEP}]
	>=dev-python/tokenize-rt-3.2.0[${PYTHON_USEDEP}]
	dev-python/pycodestyle[${PYTHON_USEDEP}]
"
