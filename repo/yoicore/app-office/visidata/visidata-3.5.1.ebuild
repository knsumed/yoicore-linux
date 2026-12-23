# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..14} )
DISTUTILS_USE_PEP517=setuptools
DISTUTILS_SINGLE_IMPL=1

inherit distutils-r1

DESCRIPTION="Terminal tool to explore and arrange tabular data"
HOMEPAGE="https://github.com/saulpw/visidata"
SRC_URI="https://github.com/saulpw/visidata/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	$(python_gen_cond_dep '
			dev-python/python-dateutil[${PYTHON_USEDEP}]
		')
"

src_prepare() {
	# Its own module falls back when mailcap is missing (removed in Python 3.13).
	sed -i -e '/standard-mailcap/d' setup.py || die
	distutils-r1_src_prepare
}
