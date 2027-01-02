# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_EXT=1
DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Fork of the original bindings for liblo"
HOMEPAGE="https://github.com/gesellkammer/pyliblo3"

LICENSE="LGPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	media-libs/liblo
"
RDEPEND="${DEPEND}"
BDEPEND="
	>=dev-python/cython-3.0[${PYTHON_USEDEP}]
"

src_prepare() {
	# Cython 3.1 dropped the Python 2 long type
	sed -i -e 's/long(value)/int(value)/; s/int, long)/int)/' pyliblo3/_liblo.pyx || die
	distutils-r1_src_prepare
}
