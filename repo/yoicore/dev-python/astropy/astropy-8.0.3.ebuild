# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_EXT=1
DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Common core package for Astronomy"
HOMEPAGE="https://www.astropy.org/"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/numpy-2.0[${PYTHON_USEDEP}]
	>=dev-python/packaging-25.0[${PYTHON_USEDEP}]
	>=dev-python/pyerfa-2.0.1.3[${PYTHON_USEDEP}]
	>=dev-python/pyyaml-6.0.0[${PYTHON_USEDEP}]
	dev-python/astropy-iers-data[${PYTHON_USEDEP}]
"
BDEPEND="
	>=dev-python/cython-3.0.0[${PYTHON_USEDEP}]
	>=dev-python/extension-helpers-1.4[${PYTHON_USEDEP}]
	>=dev-python/numpy-2.0.0[${PYTHON_USEDEP}]
	>=dev-python/pyerfa-2.0.1.3[${PYTHON_USEDEP}]
	>=dev-python/setuptools-scm-8.0.0[${PYTHON_USEDEP}]
"
