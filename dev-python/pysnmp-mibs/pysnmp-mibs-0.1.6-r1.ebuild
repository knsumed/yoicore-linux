# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
# yoiCore: our only Python is 3.14
PYTHON_COMPAT=( python3_{10..14} )
PYPI_NO_NORMALIZE=1
inherit distutils-r1 pypi

DESCRIPTION="SNMP framework in Python - MIBs"
HOMEPAGE="https://github.com/etingof/pysnmp-mibs"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

RDEPEND=">=dev-python/pysnmp-4.2.3[${PYTHON_USEDEP}]"
