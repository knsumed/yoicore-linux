# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Decoder and renderer of Japanese broadcast captions"
HOMEPAGE="https://github.com/xqq/libaribcaption"
SRC_URI="https://github.com/xqq/libaribcaption/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	media-libs/fontconfig
	media-libs/freetype:2
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=(
		-DARIBCC_SHARED_LIBRARY=ON
	)
	cmake_src_configure
}
