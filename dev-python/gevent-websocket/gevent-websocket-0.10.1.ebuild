# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYPI_NO_NORMALIZE=1
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="WebSocket library for the gevent networking library"
HOMEPAGE="https://www.gitlab.com/noppo/gevent-websocket"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-python/gevent[${PYTHON_USEDEP}]
"
