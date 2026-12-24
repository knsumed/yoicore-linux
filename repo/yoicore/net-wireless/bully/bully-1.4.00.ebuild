# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Retrieve WPA/WPA2 passphrases from an access point with WPS enabled"
HOMEPAGE="https://github.com/kimocoder/bully"
SRC_URI="
	https://github.com/kimocoder/bully/archive/refs/tags/1.4-00.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/bully-1.4-00"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	net-libs/libpcap
"
RDEPEND="
	${DEPEND}
	net-wireless/aircrack-ng
"

src_compile() {
	# the Makefile appends to CFLAGS and LDFLAGS of the environment
	emake -C src CC="$(tc-getCC)"
}

src_install() {
	dobin src/bully
	einstalldocs
}
