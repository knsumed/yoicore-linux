# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_{12..15} python3_{14..15}t pypy3_12 )

inherit distutils-r1

DESCRIPTION="A library for stubbing in Python"
HOMEPAGE="
	https://github.com/alex/pretend/
	https://pypi.org/project/pretend/
"
SRC_URI="
	https://github.com/alex/pretend/archive/v${PV}.tar.gz
		-> ${P}.gh.tar.gz
"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

EPYTEST_PLUGINS=()
distutils_enable_tests pytest
