# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PANTHEON_REPO="settings-network"

inherit pantheon

DESCRIPTION="Network page for Switchboard"

LICENSE="GPL-3"
KEYWORDS="amd64"

DEPEND="
	>=dev-libs/granite-7.8
	gui-libs/gtk:4
	gui-libs/libadwaita:1[vala]
	net-libs/libnma[vala]
	net-misc/networkmanager[vala]
	pantheon-base/switchboard
"
RDEPEND="
	${DEPEND}
	gnome-extra/nm-applet
"
BDEPEND="
	dev-libs/gobject-introspection
"
