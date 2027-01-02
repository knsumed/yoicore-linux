# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Fork of the AOSP 'platform_external_sonivox' to use outside of Android"
HOMEPAGE="https://github.com/EmbeddedSynth/sonivox"
SRC_URI="
	https://github.com/EmbeddedSynth/sonivox/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	virtual/zlib:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-cpp/gtest
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=(
		-DBUILD_TESTING=OFF
		-DBUILD_SONIVOX_STATIC=OFF
	)
	cmake_src_configure
}
