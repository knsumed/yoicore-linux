# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Wireless WPA/WPA2 PSK handshake cracking utility"
HOMEPAGE="https://github.com/joswr1ght/cowpatty"
SRC_URI="
	https://github.com/joswr1ght/cowpatty/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/openssl:=
	net-libs/libpcap
"
RDEPEND="${DEPEND}"

src_compile() {
	emake CC="$(tc-getCC)" CFLAGS="${CFLAGS} -DOPENSSL ${LDFLAGS}"
}

src_install() {
	dobin cowpatty genpmk
	einstalldocs
}
