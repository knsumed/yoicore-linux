# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=poetry
PYTHON_COMPAT=( python3_14 )

inherit distutils-r1 pypi

DESCRIPTION="A reusable version of ChaCha20Poly1305 for use with cryptography and asyncio"
HOMEPAGE="https://github.com/bdraco/chacha20poly1305-reuseable"

LICENSE="|| ( Apache-2.0 BSD )"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=dev-python/cryptography-43.0.0[${PYTHON_USEDEP}]
"
