# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="ncurses-based klondike solitaire game"
HOMEPAGE="https://github.com/mpereira/tty-solitaire"
SRC_URI="
	https://github.com/mpereira/tty-solitaire/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	sys-libs/ncurses:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_compile() {
	tc-export CC CXX PKG_CONFIG
	emake CC="${CC}" CXX="${CXX}" NCURSES_LDFLAGS="$(${PKG_CONFIG} --libs ncursesw)"
}

src_install() {
	emake DESTDIR="${D}" PREFIX="${EPREFIX}/usr" install
	einstalldocs
}
