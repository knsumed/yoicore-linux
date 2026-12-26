# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_EXT=1
DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="A Python parser for MediaWiki wikicode"
HOMEPAGE="https://github.com/earwig/mwparserfromhell"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-python/setuptools-scm-8[${PYTHON_USEDEP}]
"
