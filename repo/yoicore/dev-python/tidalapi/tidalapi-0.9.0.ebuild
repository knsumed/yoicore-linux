# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=poetry
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Unofficial API for TIDAL music streaming service"
HOMEPAGE="https://tidalapi.netlify.app"

LICENSE="LGPL-3+"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/isodate-0.7.2[${PYTHON_USEDEP}]
	>=dev-python/mpegdash-0.4.1[${PYTHON_USEDEP}]
	>=dev-python/requests-2.32.3[${PYTHON_USEDEP}]
	dev-python/python-dateutil[${PYTHON_USEDEP}]
"
