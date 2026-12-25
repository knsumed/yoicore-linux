# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson xdg

DESCRIPTION="gtklock module adding media player controls to the lockscreen"
HOMEPAGE="https://github.com/jovanlanik/gtklock-playerctl-module"
SRC_URI="
	https://github.com/jovanlanik/gtklock-playerctl-module/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	gui-apps/gtklock
	media-sound/playerctl
	net-libs/libsoup:3.0
	x11-libs/gtk+:3
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
