# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit xdg-utils

DESCRIPTION="Icon theme inspired by macOS and Material Design"
HOMEPAGE="https://github.com/keeferrourke/la-capitaine-icon-theme"
SRC_URI="https://github.com/keeferrourke/la-capitaine-icon-theme/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3 MIT"
SLOT="0"
KEYWORDS="amd64"

src_configure() { :; }

src_install() {
	insinto /usr/share/icons/la-capitaine-icon-theme
	doins -r */ index.theme
	einstalldocs
}

pkg_postinst() {
	xdg_icon_cache_update
}

pkg_postrm() {
	xdg_icon_cache_update
}
