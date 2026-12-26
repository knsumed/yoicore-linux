# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Wayland-native GUI toolkit of the Hypr ecosystem"
HOMEPAGE="https://github.com/hyprwm/hyprtoolkit"
SRC_URI="https://github.com/hyprwm/${PN}/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="BSD"
SLOT="0/${PV}"
KEYWORDS="amd64"
# The tests want a Wayland session or gtest and are not built.
RESTRICT="test"

RDEPEND="
	>=gui-libs/hyprutils-0.14.5:=
	>=dev-libs/hyprlang-0.6.8:=
	>=dev-libs/hyprgraphics-0.9.0:=
	>=gui-libs/aquamarine-0.16.0:=
	dev-cpp/abseil-cpp:=
	dev-libs/iniparser:=
	dev-libs/wayland
	media-libs/libglvnd
	media-libs/mesa
	x11-libs/cairo
	x11-libs/libdrm
	x11-libs/libxkbcommon
	x11-libs/pango
	x11-libs/pixman
"
DEPEND="
	${RDEPEND}
	dev-libs/wayland-protocols
"
BDEPEND="
	>=dev-util/hyprwayland-scanner-0.4.6
	dev-util/wayland-scanner
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=( -DBUILD_TESTING=OFF )
	cmake_src_configure
}

src_prepare() {
	# hyprgraphics 0.9 has an SPixelBuffer too.
	sed -i -e 's/^std::expected<SPixelBuffer,/std::expected<Hyprtoolkit::SPixelBuffer,/' \
		src/screencopy/WaylandScreencopyFrame.cpp || die
	cmake_src_prepare
}
