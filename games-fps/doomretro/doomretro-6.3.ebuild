# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake xdg

DESCRIPTION="The classic, refined Doom source port"
HOMEPAGE="http://doomretro.com"
SRC_URI="
	https://github.com/bradharding/doomretro/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	media-libs/libsdl2[video]
	media-libs/sdl2-mixer
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
