# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Minimalist protocol buffer decoder and encoder in C++"
HOMEPAGE="https://github.com/mapbox/protozero"
SRC_URI="
	https://github.com/mapbox/protozero/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="Apache-2.0 BSD-2"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=(
		-DBUILD_TESTING=OFF
		-DWERROR=OFF
	)
	cmake_src_configure
}
