# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PANTHEON_REPO="panel-sound"
# GTK 4 version, not tagged yet.
PANTHEON_COMMIT="8cedd76b05b79408efbb58510f78b2d9e4ba5599"

inherit pantheon

DESCRIPTION="Sound indicator for Wingpanel"

LICENSE="GPL-3"
KEYWORDS="amd64"

DEPEND="
	>=dev-libs/granite-7.8
	gui-libs/gtk:4[wayland]
	media-libs/libcanberra
	media-libs/libpulse[glib]
	pantheon-base/wingpanel
	x11-libs/libnotify
"
RDEPEND="
	${DEPEND}
	gnome-base/gnome-settings-daemon
"
