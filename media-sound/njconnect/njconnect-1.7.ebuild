# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Curses JACK connection manager"
HOMEPAGE="https://sourceforge.net/projects/njconnect"
SRC_URI="
	https://downloads.sourceforge.net/njconnect/njconnect-${PV}.tar.xz
"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	sys-libs/ncurses:=
	virtual/jack
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_compile() {
	tc-export CC PKG_CONFIG
	emake CC="${CC}" CFLAGS="${CFLAGS} $(${PKG_CONFIG} --cflags jack ncurses)" LDFLAGS="${LDFLAGS}"
}

src_install() {
	emake DESTDIR="${D}" install
	einstalldocs
}
