# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Record programmes from BBC iPlayer and BBC Sounds"
HOMEPAGE="https://github.com/get-iplayer/get_iplayer"
SRC_URI="
	https://github.com/get-iplayer/get_iplayer/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/get_iplayer-${PV}"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-lang/perl
	dev-perl/HTML-Parser
	dev-perl/HTTP-Cookies
	dev-perl/HTTP-Message
	dev-perl/LWP-Protocol-https
	dev-perl/XML-LibXML
	dev-perl/libwww-perl
	media-video/atomicparsley
	media-video/ffmpeg
"

src_compile() {
	:
}

src_install() {
	dobin get_iplayer
	doman get_iplayer.1
	einstalldocs
}
