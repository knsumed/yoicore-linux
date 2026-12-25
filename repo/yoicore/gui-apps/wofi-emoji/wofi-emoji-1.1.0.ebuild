# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Emoji picker for wofi"
HOMEPAGE="https://github.com/Zeioth/wofi-emoji"
SRC_URI="https://github.com/Zeioth/wofi-emoji/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/bash
	gui-apps/wl-clipboard
	gui-apps/wofi
	gui-apps/wtype
"

src_install() {
	dobin wofi-emoji
	einstalldocs
}
