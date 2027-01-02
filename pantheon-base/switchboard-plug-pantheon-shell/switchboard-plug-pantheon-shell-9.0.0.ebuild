# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PANTHEON_REPO="settings-desktop"

inherit pantheon

DESCRIPTION="Desktop, dock and panel page for Switchboard"

LICENSE="GPL-3"
KEYWORDS="amd64"

DEPEND="
	>=dev-libs/granite-7.8
	gui-libs/gtk:4
	gui-libs/libadwaita:1[vala]
	media-libs/gexiv2:0[vala]
	pantheon-base/switchboard
"
RDEPEND="
	${DEPEND}
	pantheon-base/gala
	pantheon-base/pantheon-settings-daemon
	pantheon-base/wingpanel
"
