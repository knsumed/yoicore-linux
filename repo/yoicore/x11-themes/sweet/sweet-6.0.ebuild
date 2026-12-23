# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Dark and colourful theme for GTK desktops"
HOMEPAGE="https://github.com/EliverLara/Sweet"
SRC_URI="https://github.com/EliverLara/Sweet/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Sweet-${PV}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	x11-themes/gtk-engines-murrine
"

src_install() {
	insinto /usr/share/themes/Sweet
	doins -r assets cinnamon gnome-shell gtk-2.0 gtk-3.0 gtk-4.0 index.theme metacity-1 xfwm4
	einstalldocs
}
