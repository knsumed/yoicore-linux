# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_EXT=1
DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Print images, colors, and stylish text to the terminal with Python"
HOMEPAGE="https://jart.github.io/fabulous"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="amd64"
