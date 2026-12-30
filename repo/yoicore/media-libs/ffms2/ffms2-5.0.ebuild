# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools

DESCRIPTION="Frame-exact access to video and audio files, on top of FFmpeg"
HOMEPAGE="https://github.com/FFMS/ffms2"
SRC_URI="https://github.com/FFMS/ffms2/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

# The source is MIT, linked with the FFmpeg of the system
LICENSE="MIT"
SLOT="0/5"
KEYWORDS="amd64"

DEPEND="
	>=media-video/ffmpeg-6.1:=
	virtual/zlib:=
"
RDEPEND="${DEPEND}"
BDEPEND="virtual/pkgconfig"

src_prepare() {
	default
	mkdir -p src/config || die
	eautoreconf
}

src_install() {
	default
	find "${ED}" -name '*.la' -delete || die
}
