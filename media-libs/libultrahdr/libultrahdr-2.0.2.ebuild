# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="The reference codec for the Ultra HDR format"
HOMEPAGE="https://github.com/google/libultrahdr"
SRC_URI="
	https://github.com/google/libultrahdr/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	media-libs/libjpeg-turbo:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-cpp/gtest
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=(
		-DUHDR_BUILD_TESTS=OFF
		-DUHDR_BUILD_EXAMPLES=OFF
	)
	cmake_src_configure
}
