# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_EXT=1
DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Read and write geographic data files"
HOMEPAGE="https://github.com/Toblerity/Fiona"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	sci-libs/gdal:=
"
RDEPEND="
	${DEPEND}
	>=dev-python/attrs-19.2.0[${PYTHON_USEDEP}]
	>=dev-python/click-8.0[${PYTHON_USEDEP}]
	>=dev-python/click-plugins-1.0[${PYTHON_USEDEP}]
	>=dev-python/cligj-0.5[${PYTHON_USEDEP}]
	dev-python/certifi[${PYTHON_USEDEP}]
"
BDEPEND="
	dev-python/cython[${PYTHON_USEDEP}]
"
