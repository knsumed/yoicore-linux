# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Compare two videos side by side"
HOMEPAGE="https://github.com/pixop/video-compare"
SRC_URI="https://github.com/pixop/video-compare/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	media-libs/libsdl2[video]
	media-libs/sdl2-ttf
	media-video/ffmpeg:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_compile() {
	emake CXX="$(tc-getCXX)"
}

src_install() {
	dobin video-compare
	einstalldocs
}
