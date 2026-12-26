# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_EXT=1
DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="JIT compiler for a subset of Python and NumPy code"
HOMEPAGE="https://numba.pydata.org"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/numpy-1.22[${PYTHON_USEDEP}]
	dev-python/llvmlite[${PYTHON_USEDEP}]
	llvm-runtimes/openmp
"
DEPEND="llvm-runtimes/openmp"
BDEPEND="
	dev-python/numpy[${PYTHON_USEDEP}]
"
