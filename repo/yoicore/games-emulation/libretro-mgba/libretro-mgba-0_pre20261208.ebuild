# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

LIBRETRO_COMMIT_SHA="0756cfb071bf1031b60777cfa02efa360a015c32"

inherit cmake

DESCRIPTION="Game Boy Advance core for RetroArch"
HOMEPAGE="https://github.com/libretro/mgba"
SRC_URI="https://github.com/libretro/mgba/archive/${LIBRETRO_COMMIT_SHA}.tar.gz -> ${P}.tar.gz"
S="${WORKDIR}/mgba-${LIBRETRO_COMMIT_SHA}"

LICENSE="MPL-2.0"
SLOT="0"
KEYWORDS="amd64"

src_configure() {
	local mycmakeargs=(
		-DBUILD_LIBRETRO=ON
		-DBUILD_SHARED=OFF
		-DBUILD_STATIC=ON
		-DDISABLE_DEPS=ON
		-DLIBMGBA_ONLY=ON
	)
	cmake_src_configure
}

src_compile() {
	cmake_src_compile mgba_libretro
}

src_install() {
	exeinto /usr/$(get_libdir)/libretro
	doexe "${BUILD_DIR}"/mgba_libretro.so
	einstalldocs
}
