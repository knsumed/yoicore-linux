# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake xdg

DESCRIPTION="Enhanced version of the strategy game Dune II"
HOMEPAGE="https://github.com/gameflorist/dunedynasty"
SRC_URI="https://github.com/gameflorist/dunedynasty/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	media-libs/allegro:5[opengl,vorbis]
	media-libs/alsa-lib
	media-libs/libglvnd
	media-libs/libmad
	media-sound/fluidsynth:=
	net-libs/enet:1.3=
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
