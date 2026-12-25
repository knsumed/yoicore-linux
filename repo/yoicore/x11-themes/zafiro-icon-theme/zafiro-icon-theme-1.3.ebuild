# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit xdg-utils

DESCRIPTION="Minimalist flat icon theme"
HOMEPAGE="https://github.com/zayronxio/Zafiro-icons"
SRC_URI="https://github.com/zayronxio/Zafiro-icons/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Zafiro-icons-${PV}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

src_install() {
	local v
	for v in Dark Light; do
		insinto /usr/share/icons/Zafiro-Icons-${v}
		doins -r ${v}/{actions,apps,categories,devices,emblems,emotes,index.theme,mimetypes,panel,places,status}
	done
	einstalldocs
}

pkg_postinst() {
	xdg_icon_cache_update
}

pkg_postrm() {
	xdg_icon_cache_update
}
