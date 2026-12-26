# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake xdg

DESCRIPTION="Comic reader and library manager"
HOMEPAGE="https://github.com/YACReader/yacreader"
SRC_URI="https://github.com/YACReader/yacreader/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-arch/libarchive:=
	app-text/poppler:=[qt6]
	dev-qt/qt5compat:6
	dev-qt/qtbase:6[concurrent,gui,network,opengl,sql,sqlite,widgets]
	dev-qt/qtdeclarative:6
	dev-qt/qtmultimedia:6
	dev-qt/qtspeech:6
	dev-qt/qtsvg:6
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-qt/qttools:6[linguist]
	dev-qt/qtshadertools:6
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=( -DBUILD_TESTS=OFF )
	cmake_src_configure
}
