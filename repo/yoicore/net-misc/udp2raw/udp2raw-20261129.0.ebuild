# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="A tunnel that turns UDP traffic into encrypted UDP/FakeTCP/ICMP traffic using raw sockets"
HOMEPAGE="https://github.com/wangyu-/udp2raw"
SRC_URI="
	https://github.com/wangyu-/udp2raw/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

src_compile() {
	emake cc_local="$(tc-getCXX)" OPT="${CXXFLAGS} ${LDFLAGS}" dynamic
}

src_install() {
	newbin udp2raw_dynamic udp2raw
	insinto /etc/udp2raw
	doins example.conf
	einstalldocs
}
