# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_EXT=1
DISTUTILS_USE_PEP517=hatchling
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="Real-time framework for Web, Mobile & Internet of Things"
HOMEPAGE="https://autobahn.readthedocs.io/"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/cbor2-6.1.0[${PYTHON_USEDEP}]
	>=dev-python/cffi-2.0.0[${PYTHON_USEDEP}]
	>=dev-python/cryptography-50[${PYTHON_USEDEP}]
	>=dev-python/hyperlink-21.0.0[${PYTHON_USEDEP}]
	>=dev-python/msgpack-1.0.2[${PYTHON_USEDEP}]
	>=dev-python/txaio-25.12.2[${PYTHON_USEDEP}]
	>=dev-python/ujson-4.0.2[${PYTHON_USEDEP}]
"
BDEPEND="
	>=dev-python/cffi-2.0.0[${PYTHON_USEDEP}]
"
