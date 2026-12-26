# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit qmake-utils xdg

DESCRIPTION="Qt clone of StarDict with full support of StarDict dictionaries"
HOMEPAGE="http://qstardict.ylsoftware.com/index.php"
SRC_URI="
	https://github.com/a-rodin/qstardict/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	dev-qt/qtbase:6=[dbus,gui,network,sql,widgets,X,xml]
	virtual/zlib:=
	x11-libs/libX11
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-qt/qttools:6[linguist]
	virtual/pkgconfig
"

src_configure() {
	eqmake6 LIB_DIR="${EPREFIX}/usr/$(get_libdir)/${PN}" DOCS_DIR="${EPREFIX}/usr/share/doc/${PF}"
}

src_install() {
	emake INSTALL_ROOT="${D}" install
}
