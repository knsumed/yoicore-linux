# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="FLTK 1.3 as a static library, for programs that do not work with 1.4"
HOMEPAGE="https://www.fltk.org/"
SRC_URI="https://github.com/fltk/fltk/releases/download/release-${PV}/fltk-${PV}-source.tar.gz"
S="${WORKDIR}/fltk-${PV}"

LICENSE="FLTK LGPL-2"
SLOT="0"
KEYWORDS="amd64"

# Beside x11-libs/fltk: everything lives in /usr/lib/fltk13.  Static, as
# dev-lang/lua55 (architecture C64): users do not need it at run time.
RDEPEND="
	media-libs/fontconfig
	media-libs/libjpeg-turbo:=
	media-libs/libpng:=
	virtual/zlib:=
	x11-libs/libX11
	x11-libs/libXcursor
	x11-libs/libXext
	x11-libs/libXfixes
	x11-libs/libXft
	x11-libs/libXinerama
	x11-libs/libXrender
"
DEPEND="${RDEPEND}
	x11-base/xorg-proto
"
BDEPEND="virtual/pkgconfig"

src_configure() {
	local mycmakeargs=(
		-DCMAKE_INSTALL_PREFIX="${EPREFIX}/usr/lib/fltk13"
		-DCMAKE_INSTALL_LIBDIR=lib
		-DCMAKE_POSITION_INDEPENDENT_CODE=ON
		-DFLTK_BUILD_TEST=OFF
		-DOPTION_BUILD_SHARED_LIBS=OFF
		-DOPTION_USE_GL=OFF
		-DOPTION_USE_SYSTEM_LIBJPEG=ON
		-DOPTION_USE_SYSTEM_LIBPNG=ON
		-DOPTION_USE_SYSTEM_ZLIB=ON
	)
	cmake_src_configure
}

src_install() {
	local DOCS=()
	cmake_src_install
	# manual pages and the menu entry of its interface designer
	rm -r "${ED}"/usr/lib/fltk13/share/{applications,icons,mime} "${ED}"/usr/share/man || die
}
