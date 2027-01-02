# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Graphics and resource utilities of the Hypr ecosystem"
HOMEPAGE="https://github.com/hyprwm/hyprgraphics"
SRC_URI="https://github.com/hyprwm/${PN}/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="BSD"
SLOT="0/${PV}"
KEYWORDS="amd64"
# The tests want a Wayland session or gtest and are not built.
RESTRICT="test"

RDEPEND="
	>=gui-libs/hyprutils-0.14.5:=
	gnome-base/librsvg:2
	media-libs/giflib:=
	media-libs/libglvnd
	media-libs/libheif:=
	media-libs/libjpeg-turbo:=
	media-libs/libjxl:=
	media-libs/libpng:=
	media-libs/libwebp:=
	media-libs/mesa
	sys-apps/file
	x11-libs/cairo
	x11-libs/libdrm
	x11-libs/pango
	x11-libs/pixman
"
DEPEND="
	${RDEPEND}
"
BDEPEND="
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=( -DBUILD_TESTING=OFF )
	cmake_src_configure
}
