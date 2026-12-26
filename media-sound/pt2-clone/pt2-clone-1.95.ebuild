# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="A highly accurate clone of the classic ProTracker 2.3D software for Amiga"
HOMEPAGE="https://16-bits.org/pt2.php"
SRC_URI="
	https://github.com/8bitbubsy/pt2-clone/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	media-libs/alsa-lib
	media-libs/libsdl2
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
