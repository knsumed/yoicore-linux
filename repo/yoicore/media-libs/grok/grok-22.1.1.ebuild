# Copyright 2023 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="World's Leading Open Source JPEG 2000 Codec"
HOMEPAGE="https://github.com/GrokImageCompression/grok"
# the release archive with the submodules
SRC_URI="https://github.com/GrokImageCompression/${PN}/releases/download/v${PV}/source-full.zip -> ${P}-full.zip"
S="${WORKDIR}/${PN}-v${PV}"

LICENSE="AGPL-3 BSD-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/libfmt:=
	media-libs/lcms:2
	media-libs/libjpeg-turbo:=
	media-libs/libpng:=
	media-libs/tiff:=
"
RDEPEND="${DEPEND}
	media-libs/exiftool
"
BDEPEND="
	app-arch/unzip
	virtual/pkgconfig
"

src_configure() {
	# the system's fmt and image libraries, not those of thirdparty/ or fetched by CMake
	local mycmakeargs=(
		-DBUILD_TESTING=OFF
		-DBUILD_SHARED_LIBS=ON
		-DGRK_BUILD_CORE_EXAMPLES=OFF
		-DGRK_BUILD_CORE_SWIG_BINDINGS=OFF
		-DGRK_BUILD_JPEG=OFF
		-DGRK_BUILD_LCMS2=OFF
		-DGRK_BUILD_LIBPNG=OFF
		-DGRK_BUILD_LIBTIFF=OFF
		-DGRK_BUILD_MERCURY=OFF
		-DSPDLOG_FMT_EXTERNAL=ON
	)
	cmake_src_configure
}
