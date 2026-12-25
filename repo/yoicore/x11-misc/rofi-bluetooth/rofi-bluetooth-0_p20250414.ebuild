# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="0cca4d4aa1c82c9373ce5da781d73683a29484c6"

DESCRIPTION="Bluetooth menu for rofi"
HOMEPAGE="https://github.com/nickclyde/rofi-bluetooth"
SRC_URI="https://github.com/nickclyde/rofi-bluetooth/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/rofi-bluetooth-${COMMIT}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/bash
	net-wireless/bluez
	x11-misc/rofi
"

src_install() {
	dobin rofi-bluetooth
	einstalldocs
}
