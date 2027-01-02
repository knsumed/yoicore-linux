# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Graceful shutdown dialog for Hyprland"
HOMEPAGE="https://github.com/hyprwm/hyprshutdown"
SRC_URI="https://github.com/hyprwm/hyprshutdown/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=gui-libs/hyprutils-0.14.5:=
	>=gui-libs/hyprtoolkit-0.8.0:=
	x11-libs/libdrm
	x11-libs/pixman
"
DEPEND="
	${RDEPEND}
	dev-cpp/glaze
"
BDEPEND="
	virtual/pkgconfig
"
