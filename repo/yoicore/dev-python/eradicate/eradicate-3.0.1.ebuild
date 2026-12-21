# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14t python3_{12..15} )

inherit distutils-r1

DESCRIPTION="Removes commented-out code from Python files"
HOMEPAGE="
	https://github.com/PyCQA/eradicate/
	https://pypi.org/project/eradicate/
"
SRC_URI="
	https://github.com/PyCQA/eradicate/archive/${PV}.tar.gz
		-> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

distutils_enable_tests unittest
