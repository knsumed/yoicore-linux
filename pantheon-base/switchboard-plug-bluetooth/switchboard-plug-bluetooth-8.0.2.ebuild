# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PANTHEON_REPO="settings-bluetooth"

inherit pantheon

DESCRIPTION="Bluetooth page for Switchboard"

LICENSE="GPL-3"
KEYWORDS="amd64"

DEPEND="
	>=dev-libs/granite-7.8
	gui-libs/gtk:4
	gui-libs/libadwaita:1[vala]
	pantheon-base/switchboard
"
RDEPEND="
	${DEPEND}
	net-wireless/bluez
	pantheon-base/pantheon-bluetooth-daemon
"
