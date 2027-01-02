# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=flit
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Python IDE focused on interactivity and introspection"
HOMEPAGE="https://pyzo.org"

LICENSE="BSD-2"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-python/pyqt6[gui,printsupport,widgets,${PYTHON_USEDEP}]
"
