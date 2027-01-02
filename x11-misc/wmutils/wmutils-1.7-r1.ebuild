# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Small tools to manipulate X windows"
HOMEPAGE="https://github.com/wmutils/core"
SRC_URI="https://github.com/wmutils/core/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/core-${PV}"

LICENSE="ISC"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	x11-libs/libxcb:=
	x11-libs/xcb-util
	x11-libs/xcb-util-cursor
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
# yoiCore: the commands wtf and lsw
RDEPEND+=" !games-misc/wtf !x11-misc/lsw"

src_compile() {
	emake CC="$(tc-getCC)" CFLAGS="${CFLAGS}" LDFLAGS="${LDFLAGS} -lxcb -lxcb-util -lxcb-cursor"
}

src_install() {
	emake DESTDIR="${D}" PREFIX="${EPREFIX}/usr" MANPREFIX="${EPREFIX}/usr/share/man" install
	einstalldocs
}
