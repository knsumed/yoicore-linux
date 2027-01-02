# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit xdg

DESCRIPTION="Mint-X icon theme of Linux Mint"
HOMEPAGE="https://github.com/linuxmint/mint-x-icons"
SRC_URI="
	https://github.com/linuxmint/mint-x-icons/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	x11-themes/hicolor-icon-theme
"

src_compile() {
	:
}

src_install() {
	insinto /usr/share
	doins -r usr/share/icons
	einstalldocs
}
