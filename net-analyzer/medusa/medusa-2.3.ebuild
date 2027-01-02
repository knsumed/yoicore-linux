# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Speedy, massively parallel and modular login brute-forcer for network"
HOMEPAGE="http://www.foofus.net/jmk/medusa/medusa.html"
SRC_URI="
	https://github.com/jmk-foofus/medusa/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-db/postgresql:=
	dev-libs/openssl:=
	net-libs/libssh2
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
