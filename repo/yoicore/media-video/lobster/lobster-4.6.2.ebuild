# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Watch films and series from the terminal"
HOMEPAGE="https://github.com/justchokingaround/lobster"
SRC_URI="https://github.com/justchokingaround/lobster/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-misc/jq
	app-shells/bash
	app-shells/fzf
	media-video/mpv
	net-misc/curl
"

src_install() {
	newbin lobster.sh lobster
	einstalldocs
}
