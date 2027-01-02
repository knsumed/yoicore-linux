# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="2c8122287e3bad5a6bf860ddd8c7e3b78cf4d451"

inherit xdg-utils

DESCRIPTION="Colourful rectangular icon theme"
HOMEPAGE="https://github.com/yeyushengfan258/Reversal-icon-theme"
SRC_URI="https://github.com/yeyushengfan258/Reversal-icon-theme/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Reversal-icon-theme-${COMMIT}"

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
