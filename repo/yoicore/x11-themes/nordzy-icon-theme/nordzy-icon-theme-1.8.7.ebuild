# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit xdg-utils

DESCRIPTION="Icon theme in the Nord colours"
HOMEPAGE="https://github.com/alvatip/Nordzy-icon"
SRC_URI="https://github.com/alvatip/Nordzy-icon/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Nordzy-icon-${PV}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	dev-util/gtk-update-icon-cache
"

src_install() {
	dodir /usr/share/icons
	./install.sh -d "${ED}/usr/share/icons" || die
	find "${ED}" -name icon-theme.cache -delete || die
	einstalldocs
}

pkg_postinst() {
	xdg_icon_cache_update
}

pkg_postrm() {
	xdg_icon_cache_update
}
