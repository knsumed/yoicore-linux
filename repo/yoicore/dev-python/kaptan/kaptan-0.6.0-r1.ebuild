# Copyright 2019-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1 pypi

DESCRIPTION="Configuration manager in your pocket"
HOMEPAGE="
	https://github.com/emre/kaptan/
	https://pypi.org/project/kaptan/
"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/pyyaml-3.13[${PYTHON_USEDEP}]
"

PATCHES=( "${FILESDIR}"/kaptan-0.6.0-ordereddict.patch )

EPYTEST_PLUGINS=()
distutils_enable_tests pytest
