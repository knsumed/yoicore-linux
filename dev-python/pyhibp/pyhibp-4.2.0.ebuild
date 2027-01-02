# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Python interface to Troy Hunt's 'Have I Been Pwned?' public API"
HOMEPAGE="https://gitlab.com/kitsunix/pyHIBP/pyHIBP"

LICENSE="AGPL-3"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/requests-2.20.0[${PYTHON_USEDEP}]
"
