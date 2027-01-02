# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit xdg-utils

DESCRIPTION="Numix icons with square shapes"
HOMEPAGE="https://github.com/numixproject/numix-icon-theme-square"
SRC_URI="https://github.com/numixproject/numix-icon-theme-square/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	x11-themes/numix-icon-theme
"

src_install() {
	insinto /usr/share/icons
	doins -r Numix-Square{,-Light}
	einstalldocs
}

pkg_postinst() {
	xdg_icon_cache_update
}

pkg_postrm() {
	xdg_icon_cache_update
}
