# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517="setuptools"
PYTHON_COMPAT=( python3_{11..14} )

inherit distutils-r1

DESCRIPTION="Implements a protobuf-based interface for Spectrum2 python-based backends"
HOMEPAGE="https://github.com/stv0g/pyspectrum2"
SRC_URI="https://github.com/stv0g/${PN}/archive/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="dev-python/protobuf[${PYTHON_USEDEP}]"
BDEPEND="dev-libs/protobuf[protoc(+)]"

src_prepare() {
	# the code made by protoc 3.6 is refused since protobuf 4
	protoc -I spectrum2 --python_out=spectrum2 protocol.proto || die
	distutils-r1_src_prepare
}
