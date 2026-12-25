# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Electrical circuit schematic drawing"
HOMEPAGE="https://schemdraw.readthedocs.io"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"
