# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake xdg

DESCRIPTION="Show information about a Hyprland system"
HOMEPAGE="https://github.com/hyprwm/hyprsysteminfo"
SRC_URI="https://github.com/hyprwm/hyprsysteminfo/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	gui-libs/hyprtoolkit:=
	gui-libs/hyprutils:=
	sys-apps/pciutils
	x11-libs/libdrm
	x11-libs/pixman
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-cpp/glaze
	virtual/pkgconfig
"
