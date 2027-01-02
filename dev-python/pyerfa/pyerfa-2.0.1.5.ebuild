# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_EXT=1
DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Bindings for ERFA routines"
HOMEPAGE="https://github.com/liberfa/pyerfa"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/numpy-1.19.3[${PYTHON_USEDEP}]
"
BDEPEND="
	>=dev-python/jinja2-2.10.3[${PYTHON_USEDEP}]
	>=dev-python/setuptools-scm-6.2[${PYTHON_USEDEP}]
	dev-python/numpy[${PYTHON_USEDEP}]
"
