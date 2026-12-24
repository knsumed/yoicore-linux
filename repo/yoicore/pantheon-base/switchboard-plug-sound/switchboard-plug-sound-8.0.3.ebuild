# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PANTHEON_REPO="settings-sound"

inherit pantheon

DESCRIPTION="Sound page for Switchboard"

LICENSE="LGPL-2.1"
KEYWORDS="amd64"

DEPEND="
	>=dev-libs/granite-7.8
	gui-libs/gtk:4[X]
	gui-libs/libadwaita:1[vala]
	media-libs/libcanberra
	media-libs/libpulse[glib]
	pantheon-base/switchboard
"
RDEPEND="
	${DEPEND}
	gnome-base/gnome-settings-daemon
"
