# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake xdg

DESCRIPTION="Split album images of audio CDs into tracks"
HOMEPAGE="https://github.com/flacon/flacon"
SRC_URI="https://github.com/flacon/flacon/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="LGPL-2.1"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-i18n/uchardet
	dev-qt/qtbase:6[gui,network,widgets]
	media-libs/taglib:=
"
RDEPEND="${DEPEND}
	media-libs/flac
	media-sound/alac_decoder
"
BDEPEND="
	dev-qt/qttools:6[linguist]
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=(
		-DBUILD_TESTS=OFF
	)
	cmake_src_configure
}
