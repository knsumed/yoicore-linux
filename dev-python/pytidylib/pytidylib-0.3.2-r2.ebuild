# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_{12..15} )

inherit distutils-r1 pypi

DESCRIPTION="Python wrapper for HTML Tidy (tidylib)"
HOMEPAGE="
	https://github.com/countergram/pytidylib/
	https://pypi.org/project/pytidylib/
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="app-text/htmltidy"
DEPEND=${RDEPEND}

EPYTEST_PLUGINS=()
distutils_enable_tests pytest
