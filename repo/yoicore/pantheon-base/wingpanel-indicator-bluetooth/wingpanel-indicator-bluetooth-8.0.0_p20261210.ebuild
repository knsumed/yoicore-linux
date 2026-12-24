# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PANTHEON_REPO="panel-bluetooth"
# GTK 4 version, not tagged yet.
PANTHEON_COMMIT="c009a9817dc4371d21cde1016cf6c836252cf2ab"

inherit pantheon

DESCRIPTION="Bluetooth indicator for Wingpanel"

LICENSE="GPL-3"
KEYWORDS="amd64"

DEPEND="
	>=dev-libs/granite-7.8
	gui-libs/gtk:4
	pantheon-base/wingpanel
"
RDEPEND="
	${DEPEND}
	net-wireless/bluez
	pantheon-base/pantheon-bluetooth-daemon
"
