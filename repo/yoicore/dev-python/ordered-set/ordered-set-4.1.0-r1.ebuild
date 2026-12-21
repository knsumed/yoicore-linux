# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=flit-core
PYPI_NO_NORMALIZE=1
PYTHON_COMPAT=( python3_{12..15} )

inherit distutils-r1 pypi

DESCRIPTION="A mutable set that remembers the order of its entries"
HOMEPAGE="
	https://github.com/rspeer/ordered-set/
	https://pypi.org/project/ordered-set/
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

EPYTEST_PLUGINS=()
distutils_enable_tests pytest
