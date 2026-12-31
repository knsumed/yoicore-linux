# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop xdg

DESCRIPTION="Super Mario Bros. with a portal gun"
HOMEPAGE="http://stabyourself.net/mari0"
SRC_URI="
	https://github.com/Stabyourself/mari0/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	games-engines/love:0
"
BDEPEND="
	app-arch/zip
"

src_compile() {
	zip -9 -q -r "${T}"/mari0.love . -x '.git*' || die
}

src_install() {
	insinto /usr/share/mari0
	doins "${T}"/mari0.love
	newbin - mari0 <<-EOF
		#!/bin/sh
		exec love "${EPREFIX}/usr/share/mari0/mari0.love" "\$@"
	EOF
	make_desktop_entry mari0 Mari0 applications-games "Game;ArcadeGame"
	einstalldocs
}
