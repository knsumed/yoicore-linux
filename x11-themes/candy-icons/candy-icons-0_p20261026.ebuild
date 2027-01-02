# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="750fe2ca7909a721179ec34336042b15808d8ab9"

inherit xdg-utils

DESCRIPTION="Icon theme with sweet gradients"
HOMEPAGE="https://github.com/EliverLara/candy-icons"
SRC_URI="https://github.com/EliverLara/candy-icons/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/candy-icons-${COMMIT}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	kde-frameworks/breeze-icons
"

src_install() {
	insinto /usr/share/icons/candy-icons
	doins -r apps devices index.theme mimetypes places preferences status
	einstalldocs
}

pkg_postinst() {
	xdg_icon_cache_update
}

pkg_postrm() {
	xdg_icon_cache_update
}
