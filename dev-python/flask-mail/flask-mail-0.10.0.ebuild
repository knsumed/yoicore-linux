# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=flit
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Flask extension providing simple email sending capabilities"
HOMEPAGE="https://github.com/pallets-eco/flask-mail/"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-python/blinker[${PYTHON_USEDEP}]
	dev-python/flask[${PYTHON_USEDEP}]
"
