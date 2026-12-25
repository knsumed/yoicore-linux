# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Qt plugin to read and write AVIF images"
HOMEPAGE="https://github.com/novomesk/qt-avif-image-plugin"
SRC_URI="https://github.com/novomesk/qt-avif-image-plugin/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="BSD-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-qt/qtbase:6[gui]
	media-libs/libavif:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	kde-frameworks/extra-cmake-modules:0
"

src_configure() {
	local mycmakeargs=(
		-DQT_MAJOR_VERSION=6
	)
	cmake_src_configure
}
