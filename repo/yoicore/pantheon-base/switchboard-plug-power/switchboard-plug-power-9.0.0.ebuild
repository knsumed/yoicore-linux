# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PANTHEON_REPO="settings-power"

inherit pantheon

DESCRIPTION="Power page for Switchboard"

LICENSE="GPL-2"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	>=dev-libs/granite-7.8
	gui-libs/gtk:4
	gui-libs/libadwaita:1[vala]
	pantheon-base/switchboard
	sys-apps/dbus
	sys-auth/polkit
"
RDEPEND="
	${DEPEND}
	gnome-base/gnome-settings-daemon
	pantheon-base/pantheon-settings-daemon
"
