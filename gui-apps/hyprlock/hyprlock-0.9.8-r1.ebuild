# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Screen lock for Hyprland"
HOMEPAGE="https://github.com/hyprwm/hyprlock"
SRC_URI="https://github.com/hyprwm/${PN}/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=gui-libs/hyprutils-0.14.5:=
	>=dev-libs/hyprlang-0.6.8:=
	>=dev-libs/hyprgraphics-0.9.0:=
	dev-cpp/sdbus-c++:=
	dev-libs/wayland
	media-libs/libglvnd
	media-libs/mesa
	sys-libs/pam
	x11-libs/cairo
	x11-libs/libdrm
	x11-libs/libxkbcommon
	x11-libs/pango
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

src_prepare() {
	# yoiCore: the name of the layout in use, not "en" for each one
	sed -i -e 's/\$LAYOUT\[en,ru\]/$LAYOUT/' assets/example.conf || die
	grep -q 'text = $LAYOUT$' assets/example.conf || die
	cmake_src_prepare
}

src_install() {
	cmake_src_install

	# yoiCore: hyprlock stops without a configuration
	insinto /etc/xdg/hypr
	newins assets/example.conf hyprlock.conf
}
