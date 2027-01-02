# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_EXT=1
DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1

DESCRIPTION="PPMd compression and decompression for Python"
HOMEPAGE="https://pypi.org/project/pyppmd/"
SRC_URI="
	https://files.pythonhosted.org/packages/source/p/pyppmd/pyppmd-${PV}.tar.gz
"

LICENSE="LGPL-2.1+"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	dev-python/setuptools-scm[${PYTHON_USEDEP}]
"
