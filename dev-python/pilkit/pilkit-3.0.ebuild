# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="A collection of utilities for working with PIL (the Python Imaging Library)"
HOMEPAGE="http://github.com/matthewwithanm/pilkit/"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/pillow-7.0[${PYTHON_USEDEP}]
"
