# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit xdg-utils

DESCRIPTION="Icon theme in the Gruvbox colours"
HOMEPAGE="https://github.com/SylEleuth/gruvbox-plus-icon-pack"
SRC_URI="https://github.com/SylEleuth/gruvbox-plus-icon-pack/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/gruvbox-plus-icon-pack-${PV}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

src_install() {
	insinto /usr/share/icons
	doins -r Gruvbox-Plus-{Dark,Light}
	find "${ED}" -name icon-theme.cache -delete || die
	einstalldocs
}

pkg_postinst() {
	xdg_icon_cache_update
}

pkg_postrm() {
	xdg_icon_cache_update
}
