# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit qmake-utils xdg

# yoiCore: the parts; without them it has only a few bricks to build with
LIBRARY_PV="26.08"

DESCRIPTION="A CAD program for creating virtual LEGO models"
HOMEPAGE="http://leocad.org"
SRC_URI="
	https://github.com/leozide/leocad/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	https://github.com/leozide/leocad/releases/download/v${PV}/Library-${LIBRARY_PV}.zip
		-> ${PN}-library-${LIBRARY_PV}.zip
"

LICENSE="GPL-2 CC-BY-2.0 CC-BY-4.0"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-qt/qtbase:6[gui,widgets]
	media-libs/libglvnd
	virtual/zlib:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	app-arch/unzip
	dev-qt/qttools:6[linguist]
	virtual/pkgconfig
"

src_configure() {
	eqmake6 PREFIX="${EPREFIX}/usr" DISABLE_UPDATE_CHECK=1
}

src_install() {
	emake INSTALL_ROOT="${D}" install
	einstalldocs

	insinto /usr/share/leocad
	doins "${WORKDIR}"/library.bin
}
