# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit xdg-utils

DESCRIPTION="Material Design icon theme based on Paper"
HOMEPAGE="https://github.com/vinceliuice/vimix-icon-theme"
SRC_URI="https://github.com/vinceliuice/vimix-icon-theme/archive/refs/tags/2025-08-26.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Vimix-icon-theme-2025-08-26"

LICENSE="CC-BY-SA-4.0"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	dev-util/gtk-update-icon-cache
"

src_install() {
	dodir /usr/share/icons
	./install.sh -d "${ED}/usr/share/icons" -a || die
	find "${ED}" -name icon-theme.cache -delete || die
	einstalldocs
}

pkg_postinst() {
	xdg_icon_cache_update
}

pkg_postrm() {
	xdg_icon_cache_update
}
