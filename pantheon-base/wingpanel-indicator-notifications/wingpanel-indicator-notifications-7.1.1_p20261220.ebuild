# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PANTHEON_REPO="panel-notifications"
# GTK 4 version, not tagged yet.
PANTHEON_COMMIT="e234ecc5138fff0ee591b3694adaf0382769285f"

inherit pantheon

DESCRIPTION="Notifications indicator for Wingpanel"

LICENSE="GPL-3"
KEYWORDS="amd64"

DEPEND="
	>=dev-libs/granite-7.8
	gui-libs/gtk:4
	gui-libs/libadwaita:1[vala]
	pantheon-base/wingpanel
"
RDEPEND="
	${DEPEND}
	pantheon-base/pantheon-notifications
"
