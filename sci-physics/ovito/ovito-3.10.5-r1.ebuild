# Copyright 2024 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Open Visualization Tool"
HOMEPAGE="https://www.ovito.org"

ICON="${PN}_icon.png"
# upstream closed its repository; the archives of these forks have the digest of the original
SRC_URI="
	https://gitlab.com/roncofaber/${PN}/-/archive/v${PV}/${PN}-v${PV}.tar.bz2
	https://gitlab.com/rcapps/${PN}/-/archive/v${PV}/${PN}-v${PV}.tar.bz2
	https://www.ovito.org/wp-content/uploads/logo_rgb-768x737.png -> ${ICON}
"
S="${WORKDIR}/${PN}-v${PV}"

LICENSE="GPL-3"
SLOT="0"

KEYWORDS="amd64"

inherit cmake desktop

DEPEND="
	dev-libs/boost
	dev-libs/c-blosc
	dev-qt/qtbase:6[opengl,gui]
	dev-qt/qtsvg:6
	media-video/ffmpeg
	sci-libs/hdf5
	sci-libs/netcdf
"

src_prepare() {
	# gone in FFmpeg 8; avcodec_free_context() follows anyway
	sed -i -e '/^    if(_codecContext)$/{N;/avcodec_close/d}' \
		src/ovito/core/utilities/io/video/VideoEncoder.cpp || die
	cmake_src_prepare
}

src_configure() {
	cmake_src_configure
}

src_install() {
	cmake_src_install

	domenu "${FILESDIR}/ovito.desktop"
	newicon "${DISTDIR}/${ICON}" ovito.png
}
