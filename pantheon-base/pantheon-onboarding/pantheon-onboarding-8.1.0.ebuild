# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit pantheon

DESCRIPTION="Welcome assistant of the Pantheon desktop"

LICENSE="GPL-3"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	>=dev-libs/granite-7.8
	dev-libs/libgee:0.8=
	gui-libs/gtk:4
	gui-libs/libadwaita:1[vala]
	x11-libs/pantheon-wayland
"
RDEPEND="
	${DEPEND}
	pantheon-base/pantheon-settings-daemon
"
