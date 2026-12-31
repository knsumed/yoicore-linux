# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools qmake-utils xdg

DESCRIPTION="Viewer for DjVu documents"
HOMEPAGE="http://djvu.sourceforge.net/djview4.html"
SRC_URI="
	https://downloads.sourceforge.net/djvu/djview-${PV}.tar.gz
"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-text/djvu
	dev-qt/qt5compat:6
	dev-qt/qtbase:6[gui,network,widgets]
	media-libs/tiff:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-qt/qttools:6[linguist]
	virtual/pkgconfig
"

src_prepare() {
	default
	# the generated files are older than their sources
	eautoreconf
}

src_configure() {
	QMAKE="$(qt6_get_bindir)"/qmake econf --disable-nsdejavu
}

src_install() {
	default
	# the command of the menu entry
	dosym djview /usr/bin/djview4
}
