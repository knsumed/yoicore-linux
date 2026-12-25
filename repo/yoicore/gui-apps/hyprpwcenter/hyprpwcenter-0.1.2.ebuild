# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="A GUI Pipewire control center"
HOMEPAGE="https://github.com/hyprwm/hyprpwcenter"
SRC_URI="
	https://github.com/hyprwm/hyprpwcenter/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	gui-libs/hyprtoolkit
	gui-libs/hyprutils
	media-video/pipewire:=
	x11-libs/libdrm
	x11-libs/pixman
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
