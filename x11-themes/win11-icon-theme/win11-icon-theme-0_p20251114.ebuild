# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="a5b460a407da143b32f19a503d7fcebb3edf2371"

inherit xdg-utils

DESCRIPTION="Icon theme in the style of Windows 11"
HOMEPAGE="https://github.com/yeyushengfan258/Win11-icon-theme"
SRC_URI="https://github.com/yeyushengfan258/Win11-icon-theme/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Win11-icon-theme-${COMMIT}"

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
