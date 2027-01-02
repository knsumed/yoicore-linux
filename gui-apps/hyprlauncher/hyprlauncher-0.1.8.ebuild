# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Application launcher for Hyprland"
HOMEPAGE="https://github.com/hyprwm/hyprlauncher"
SRC_URI="https://github.com/hyprwm/hyprlauncher/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=gui-libs/hyprutils-0.14.5:=
	>=gui-libs/hyprtoolkit-0.8.0:=
	x11-libs/libdrm
	x11-libs/pixman
	>=dev-libs/hyprlang-0.6.8:=
	>=gui-libs/hyprwire-0.3.1:=
	dev-libs/icu:=
	media-libs/fontconfig
	sci-libs/libqalculate:=
	x11-libs/libxkbcommon
"
DEPEND="
	${RDEPEND}
"
BDEPEND="
	>=dev-util/hyprwayland-scanner-0.4.6
	dev-util/wayland-scanner
	virtual/pkgconfig
"
