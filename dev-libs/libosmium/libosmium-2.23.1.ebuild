# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Fast and flexible C++ library for working with OpenStreetMap data"
HOMEPAGE="https://osmcode.org/libosmium"
SRC_URI="
	https://github.com/osmcode/libosmium/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="Boost-1.0"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-arch/bzip2:=
	dev-cpp/protozero
	dev-libs/boost:=
	dev-libs/expat
	virtual/zlib:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=(
		-DINSTALL_GDALCPP=ON
		-DBUILD_EXAMPLES=OFF
		-DBUILD_BENCHMARKS=OFF
	)
	cmake_src_configure
}
