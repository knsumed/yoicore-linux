# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_EXT=1
DISTUTILS_USE_PEP517=scikit-build-core
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="High quality, one-dimensional sample-rate conversion library for Python"
HOMEPAGE="https://github.com/dofuuz/python-soxr"

LICENSE="LGPL-2.1+"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-python/numpy[${PYTHON_USEDEP}]
"
BDEPEND="
	>=dev-python/setuptools-scm-6.2[${PYTHON_USEDEP}]
	dev-python/nanobind[${PYTHON_USEDEP}]
"
