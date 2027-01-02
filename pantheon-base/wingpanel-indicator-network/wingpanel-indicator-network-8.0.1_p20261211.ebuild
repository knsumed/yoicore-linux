# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PANTHEON_REPO="panel-network"
# GTK 4 version, not tagged yet.
PANTHEON_COMMIT="ec0aea42b751288980cee3ac423cfe26df834e74"

inherit pantheon

DESCRIPTION="Network indicator for Wingpanel"

LICENSE="GPL-3"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	>=dev-libs/granite-7.8
	gui-libs/gtk:4
	net-libs/libnma[vala]
	net-misc/networkmanager[vala]
	pantheon-base/wingpanel
	sys-auth/polkit
"
RDEPEND="
	${DEPEND}
	net-misc/networkmanager
"
BDEPEND="
	dev-libs/gobject-introspection
"
