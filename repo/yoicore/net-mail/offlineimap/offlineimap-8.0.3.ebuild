# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Synchronizes emails between two repositories"
HOMEPAGE="http://www.offlineimap.org"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/imaplib2-3.5[${PYTHON_USEDEP}]
	app-misc/ca-certificates
	dev-python/distro[${PYTHON_USEDEP}]
	dev-python/rfc6555[${PYTHON_USEDEP}]
"
