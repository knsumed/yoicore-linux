# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Power menu mode for rofi"
HOMEPAGE="https://github.com/jluttine/rofi-power-menu"
SRC_URI="https://github.com/jluttine/rofi-power-menu/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/bash
	x11-misc/rofi
"

src_prepare() {
	default
	# yoiCore has no systemd: elogind's command sleeps, restarts and shuts down
	sed -i 's/systemctl/loginctl/' rofi-power-menu || die
}

src_install() {
	dobin rofi-power-menu
	einstalldocs
}
