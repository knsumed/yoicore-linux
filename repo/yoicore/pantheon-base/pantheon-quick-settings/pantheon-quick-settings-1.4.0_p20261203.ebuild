# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# GTK 4 version, not tagged yet.
PANTHEON_COMMIT="24a5608e2eeef71daaa2942f61725fa0811b38e1"

inherit pantheon

DESCRIPTION="Quick settings indicator for Wingpanel"

LICENSE="GPL-3+"
KEYWORDS="amd64"

DEPEND="
	>=dev-libs/granite-7.8
	dev-libs/libportal:=[vala]
	dev-libs/packagekit-glib2
	dev-libs/wayland
	gui-libs/gtk:4[wayland]
	gui-libs/libadwaita:1[vala]
	pantheon-base/wingpanel
	sys-apps/accountsservice[vala]
"
RDEPEND="
	${DEPEND}
	pantheon-base/pantheon-settings-daemon
"
BDEPEND="
	dev-util/wayland-scanner
"
