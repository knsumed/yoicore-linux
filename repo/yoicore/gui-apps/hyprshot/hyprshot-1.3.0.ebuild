# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Screenshot utility for Hyprland"
HOMEPAGE="https://github.com/Gustash/Hyprshot"
SRC_URI="
	https://github.com/Gustash/Hyprshot/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/Hyprshot-${PV}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-misc/jq
	app-shells/bash
	gui-apps/grim
	gui-apps/slurp
	gui-apps/wl-clipboard
	x11-libs/libnotify
"

src_install() {
	dobin hyprshot
	einstalldocs
}
