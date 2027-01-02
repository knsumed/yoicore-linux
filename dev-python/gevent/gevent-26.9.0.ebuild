# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_EXT=1
DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1

DESCRIPTION="Coroutine-based network library for Python"
HOMEPAGE="https://www.gevent.org"
SRC_URI="
	https://files.pythonhosted.org/packages/source/g/gevent/gevent-${PV}.tar.gz
"

LICENSE="MIT PSF-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/libev:=
	dev-libs/libuv:=
	net-dns/c-ares:=
"
RDEPEND="
	${DEPEND}
	dev-python/cffi[${PYTHON_USEDEP}]
	dev-python/greenlet[${PYTHON_USEDEP}]
	dev-python/zope-event[${PYTHON_USEDEP}]
	dev-python/zope-interface[${PYTHON_USEDEP}]
"
BDEPEND="
	dev-python/cffi[${PYTHON_USEDEP}]
	dev-python/cython[${PYTHON_USEDEP}]
	virtual/pkgconfig
"

python_configure_all() {
	export GEVENTSETUP_EMBED=0
}
