# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Set the wallpaper with Imlib2 on one or more monitors"
HOMEPAGE="https://github.com/ttzhou/setroot"
SRC_URI="https://github.com/ttzhou/setroot/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	media-libs/imlib2[X]
	x11-libs/libX11
	x11-libs/libXinerama
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_compile() {
	emake CC="$(tc-getCC)" OFLAG="${CFLAGS}" xinerama=1
}

src_install() {
	emake DESTDIR="${D}" PREFIX="${EPREFIX}/usr" xinerama=1 install
	einstalldocs
}
