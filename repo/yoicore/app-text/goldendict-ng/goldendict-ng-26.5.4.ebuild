# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake xdg

DESCRIPTION="Dictionary lookup program for many formats, successor of GoldenDict"
HOMEPAGE="https://xiaoyifang.github.io/goldendict-ng/"
SRC_URI="
	https://github.com/xiaoyifang/goldendict-ng/archive/refs/tags/v26.5.4-Release.ea1a9803.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/goldendict-ng-${PV}-Release.ea1a9803"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-arch/bzip2:=
	app-arch/xz-utils
	app-i18n/opencc:=
	app-text/hunspell:=
	dev-cpp/tomlplusplus
	dev-libs/libfmt:=
	dev-libs/lzo:2
	dev-libs/xapian:=
	dev-qt/qt5compat:6
	dev-qt/qtbase:6[concurrent,gui,network,widgets,xml]
	dev-qt/qtmultimedia:6
	dev-qt/qtsvg:6
	dev-qt/qtwebengine:6[widgets]
	media-libs/libvorbis
	sys-libs/zlib:=
	virtual/libiconv
	x11-libs/libX11
	x11-libs/libXtst
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-qt/qttools:6[linguist]
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=(
		# its library is a separate repository
		-DWITH_EPWING_SUPPORT=OFF
		-DWITH_FFMPEG_PLAYER=OFF
		-DWITH_TTS=OFF
		-DWITH_ZIM=OFF
	)
	cmake_src_configure
}
