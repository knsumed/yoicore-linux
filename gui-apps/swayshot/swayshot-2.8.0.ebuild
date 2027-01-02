# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Screenshot script for Sway"
HOMEPAGE="https://github.com/vitalijr2/swayshot"
SRC_URI="https://github.com/vitalijr2/swayshot/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-misc/jq
	gui-apps/grim
	gui-apps/slurp
	gui-apps/wl-clipboard
	gui-wm/sway
"

src_install() {
	newbin swayshot.sh swayshot
	einstalldocs
}
