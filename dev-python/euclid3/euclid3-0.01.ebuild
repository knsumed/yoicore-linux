# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="2D and 3D vector, matrix, quaternion and geometry module"
HOMEPAGE="http://partiallydisassembled.net/euclid.html"

LICENSE="LGPL-2.1+"
SLOT="0"
KEYWORDS="amd64"
