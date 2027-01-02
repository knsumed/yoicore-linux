# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PANTHEON_REPO="panel-nightlight"
# GTK 4 version, not tagged yet.
PANTHEON_COMMIT="13c1e311fe0d9b3aa47a68ff3d282c914201f004"

inherit pantheon

DESCRIPTION="Nightlight indicator for Wingpanel"

LICENSE="GPL-2"
KEYWORDS="amd64"

DEPEND="
	>=dev-libs/granite-7.8
	gui-libs/gtk:4
	pantheon-base/wingpanel
"
RDEPEND="
	${DEPEND}
	gnome-base/gnome-settings-daemon
"
