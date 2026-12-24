# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit font

DESCRIPTION="Icon fonts for terminal prompts"
HOMEPAGE="https://github.com/gabrielelana/awesome-terminal-fonts"
SRC_URI="
	https://github.com/gabrielelana/awesome-terminal-fonts/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT OFL-1.1"
SLOT="0"
KEYWORDS="amd64"

FONT_S="${S}/build"

src_install() {
	font_src_install
	insinto /usr/share/fontconfig/conf.avail
	doins config/10-symbols.conf
	insinto /usr/share/${PN}
	doins build/*.sh
}
