# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="xdg-desktop-portal backend for Hyprland (screen sharing, global shortcuts)"
HOMEPAGE="https://github.com/hyprwm/xdg-desktop-portal-hyprland"
SRC_URI="https://github.com/hyprwm/${PN}/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=gui-libs/hyprutils-0.14.5:=
	>=dev-libs/hyprlang-0.6.8:=
	dev-cpp/sdbus-c++:=
	dev-libs/wayland
	>=gui-libs/hyprtoolkit-0.8.0:=
	media-libs/mesa
	media-video/pipewire:=
	sys-apps/util-linux
	sys-apps/xdg-desktop-portal
	x11-libs/libdrm
"
DEPEND="
	${RDEPEND}
	>=dev-libs/hyprland-protocols-0.8.0
	dev-libs/wayland-protocols
"
BDEPEND="
	>=dev-util/hyprwayland-scanner-0.4.6
	dev-util/wayland-scanner
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=( -DBUILD_TESTING=OFF -DSYSTEMD_SERVICES=OFF )
	cmake_src_configure
}
