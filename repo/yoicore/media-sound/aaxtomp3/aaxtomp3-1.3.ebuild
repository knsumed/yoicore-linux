# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Convert Audible files to MP3, FLAC, M4A or Opus"
HOMEPAGE="https://github.com/KrumpetPirate/AAXtoMP3"
SRC_URI="https://github.com/KrumpetPirate/AAXtoMP3/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/AAXtoMP3-${PV}"

LICENSE="WTFPL-2"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-misc/jq
	app-shells/bash
	media-video/ffmpeg
	media-video/mediainfo
"

src_install() {
	dobin AAXtoMP3 interactiveAAXtoMP3
	einstalldocs
}
