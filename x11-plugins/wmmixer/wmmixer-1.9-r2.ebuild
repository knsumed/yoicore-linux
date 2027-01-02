# Copyright 1999-2022 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit flag-o-matic

DESCRIPTION="A mixer designed for WindowMaker"
HOMEPAGE="https://www.dockapps.net/wmmixer"
SRC_URI="https://www.dockapps.net/download/${P}.tar.gz"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"
IUSE=""

RDEPEND="x11-libs/libX11
	x11-libs/libXext
	x11-libs/libXpm"
DEPEND="${RDEPEND}
	x11-base/xorg-proto"
# yoiCore: it only knows /dev/mixer, which our kernel does not have
RDEPEND+=" media-libs/alsa-oss"

src_configure() {
	# yoiCore: aoss does not catch the __open_2 of fortified programs
	append-flags -D_FORTIFY_SOURCE=0
	default
}

src_prepare() {
	default
	sed -e "s/Audio;/\0AudioVideo;/" -e "s/^Exec=/&aoss /" -i ${PN}.desktop || die
}
