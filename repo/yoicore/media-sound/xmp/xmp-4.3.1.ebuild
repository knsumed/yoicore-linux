# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools

DESCRIPTION="Command line player for tracker module music"
HOMEPAGE="https://xmp.sourceforge.net"
SRC_URI="
	https://github.com/libxmp/xmp-cli/archive/refs/tags/xmp-4.3.1.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/xmp-cli-xmp-${PV}"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	>=media-libs/libxmp-4.4
	media-libs/alsa-lib
	media-libs/libpulse
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_prepare() {
	default
	mkdir -p build-aux || die
	eautoreconf
}

src_configure() {
	econf --enable-alsa --enable-pulseaudio
}
