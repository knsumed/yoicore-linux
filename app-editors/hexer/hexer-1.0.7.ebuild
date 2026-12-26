# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Multi buffer editor for binary files with vi-like interface"
HOMEPAGE="https://devel.ringlet.net/editors/hexer"
SRC_URI="
	https://devel.ringlet.net/files/editors/hexer/hexer-${PV}.tar.gz
"

LICENSE="BSD BSD-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	sys-libs/ncurses:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_prepare() {
	default
	# the header turns a warning into an error
	sed -i '/pragma GCC diagnostic error/d' set.h || die
}

src_compile() {
	tc-export CC CXX PKG_CONFIG
	emake CC="${CC}" LTERMCAP="$(${PKG_CONFIG} --libs ncurses)"
}

src_install() {
	emake DESTDIR="${D}" PREFIX="${EPREFIX}/usr" INSTALLBIN=install \
		MANDIR="${EPREFIX}/usr/share/man/man1" DOCSDIR="${EPREFIX}/usr/share/doc/${PF}" install
	einstalldocs
}
