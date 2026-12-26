# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PANTHEON_REPO="panel-datetime"
# GTK 4 version, not tagged yet.
PANTHEON_COMMIT="330132f7e6e0089f93db838b0cbf320926a78294"

inherit pantheon

DESCRIPTION="Date and time indicator for Wingpanel"

LICENSE="GPL-3"
KEYWORDS="amd64"

DEPEND="
	>=dev-libs/granite-7.8
	dev-libs/libical:=[glib,vala]
	gnome-extra/evolution-data-server:=[vala]
	gui-libs/gtk:4
	gui-libs/libadwaita:1[vala]
	pantheon-base/wingpanel
"
RDEPEND="${DEPEND}"
