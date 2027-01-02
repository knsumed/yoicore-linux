# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="Overview of the workspaces of sway"
HOMEPAGE="https://github.com/milgra/sov"
SRC_URI="https://github.com/milgra/sov/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/wayland
	media-libs/freetype:2
	media-libs/libglvnd
	media-libs/libpng:=
	x11-libs/libxkbcommon
"
RDEPEND="${DEPEND}
	gui-wm/sway
"
BDEPEND="
	dev-libs/wayland-protocols
	dev-util/wayland-scanner
	virtual/pkgconfig
"
