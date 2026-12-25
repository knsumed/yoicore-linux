# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Import names that are only resolved when they are used"
HOMEPAGE="https://github.com/zopefoundation/zope.deferredimport"

LICENSE="ZPL"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-python/zope-proxy[${PYTHON_USEDEP}]
"
