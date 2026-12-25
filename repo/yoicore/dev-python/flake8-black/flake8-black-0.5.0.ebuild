# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Flake8 plugin to call black as a code style validator"
HOMEPAGE="https://github.com/peterjc/flake8-black"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/black-22.1.0[${PYTHON_USEDEP}]
	>=dev-python/flake8-3[${PYTHON_USEDEP}]
"
BDEPEND="
	>=dev-python/pip-21.3[${PYTHON_USEDEP}]
"
