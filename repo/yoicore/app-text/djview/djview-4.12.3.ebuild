# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit xdg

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
	dev-qt/qtbase:6[gui,widgets]
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-qt/qttools:6[linguist]
	virtual/pkgconfig
"

src_configure() {
	econf --disable-nsdejavu
}
