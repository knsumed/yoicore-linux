# Copyright 1999-2024 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=poetry
# yoiCore: our only Python is 3.14
PYTHON_COMPAT=( python3_{10..14} )
inherit distutils-r1 pypi

DESCRIPTION="Pure-Python SNMP management tools"
HOMEPAGE="
	https://github.com/lextudio/snmpclitools/
	https://pypi.org/project/snmpclitools/
"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/pysnmp-7[${PYTHON_USEDEP}]
"
# yoiCore: the same commands (snmpget, snmpwalk, ...)
RDEPEND+=" !net-analyzer/net-snmp"

PATCHES=(
	"${FILESDIR}"/${P}-pysnmp-7.patch
)

# TODO: doc
#distutils_enable_sphinx docs/source \
#	dev-python/sphinx-copybutton dev-python/sphinx-notfound-page dev-python/sphinx-sitemap
