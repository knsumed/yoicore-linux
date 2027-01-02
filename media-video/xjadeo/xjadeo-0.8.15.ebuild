# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools

DESCRIPTION="A simple video player that is synchronized to jack transport"
HOMEPAGE="https://github.com/x42/xjadeo"
SRC_URI="
	https://github.com/x42/xjadeo/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	media-libs/alsa-lib
	media-libs/freetype:2
	media-libs/imlib2
	media-libs/libglvnd
	media-libs/liblo
	media-libs/libltc
	media-video/ffmpeg:=
	virtual/glu
	virtual/jack
	x11-libs/libX11
	x11-libs/libXext
	x11-libs/libXpm
	x11-libs/libXv
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/glu
	virtual/pkgconfig
"

src_prepare() {
	default
	eautoreconf
}
