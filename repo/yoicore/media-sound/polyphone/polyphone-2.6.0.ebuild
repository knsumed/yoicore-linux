# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake xdg

DESCRIPTION="A soundfont editor for quickly designing musical instruments"
HOMEPAGE="https://polyphone-soundfonts.com/en"
SRC_URI="
	https://github.com/davy7125/polyphone/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/openssl:=
	dev-qt/qtbase:6[gui,widgets]
	dev-qt/qtsvg:6
	media-libs/alsa-lib
	media-libs/libogg
	media-libs/libsndfile
	media-libs/libvorbis
	media-libs/rtaudio
	media-libs/rtmidi
	media-libs/stk
	virtual/jack
	virtual/zlib:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-qt/qttools:6[linguist]
	virtual/pkgconfig
"
