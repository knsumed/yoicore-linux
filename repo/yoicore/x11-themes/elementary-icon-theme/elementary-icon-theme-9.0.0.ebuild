# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson xdg

DESCRIPTION="Icon theme of elementary OS"
HOMEPAGE="https://github.com/elementary/icons"
SRC_URI="https://github.com/elementary/icons/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/icons-${PV}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	dev-util/gtk-update-icon-cache
	sys-devel/gettext
	gnome-base/librsvg:2
	x11-apps/xcursorgen
"

src_configure() {
	local emesonargs=( -Dvolume_icons=false -Dpalettes=false )
	meson_src_configure
}
