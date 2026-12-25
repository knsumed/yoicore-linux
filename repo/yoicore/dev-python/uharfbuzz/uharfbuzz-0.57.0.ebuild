# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_EXT=1
DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Streamlined Cython bindings for the harfbuzz shaping engine"
HOMEPAGE="https://github.com/trufont/uharfbuzz"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-python/cython-3.1[${PYTHON_USEDEP}]
	>=dev-python/setuptools-scm-2.1[${PYTHON_USEDEP}]
	dev-python/pkgconfig[${PYTHON_USEDEP}]
"
