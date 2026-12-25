# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="40a5d36e50437901c7eaa1119bb9ae8006e2fe5c"

inherit xdg-utils

DESCRIPTION="Folder icons that match the Sweet themes"
HOMEPAGE="https://github.com/EliverLara/Sweet-folders"
SRC_URI="https://github.com/EliverLara/Sweet-folders/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Sweet-folders-${COMMIT}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	x11-themes/candy-icons
"

src_install() {
	insinto /usr/share/icons
	doins -r Sweet-*
	einstalldocs
}

pkg_postinst() {
	xdg_icon_cache_update
}

pkg_postrm() {
	xdg_icon_cache_update
}
