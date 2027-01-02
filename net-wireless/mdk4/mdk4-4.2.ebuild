# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="A tool to exploit common IEEE 802.11 protocol weaknesses"
HOMEPAGE="https://github.com/aircrack-ng/mdk4"
SRC_URI="
	https://github.com/aircrack-ng/mdk4/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/libnl:3
	net-libs/libpcap
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_prepare() {
	default
	sed -i "/gzip/d" Makefile || die
	# proofs of concept, copied to /usr/local/src
	sed -i "/usr\/local/d" src/Makefile || die
}

src_compile() {
	emake CC="$(tc-getCC)"
}

src_install() {
	# DESTDIR does not reach its subdirectories
	emake PREFIX="${ED}"/usr install
	einstalldocs
}
