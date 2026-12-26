# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PANTHEON_REPO="settings-useraccounts"

inherit pantheon

DESCRIPTION="User accounts page for Switchboard"

LICENSE="LGPL-3"
KEYWORDS="amd64"

DEPEND="
	>=dev-libs/granite-7.8
	dev-libs/libgee:0.8=
	dev-libs/libpwquality
	gnome-base/gnome-desktop:4=
	gui-libs/gtk:4
	gui-libs/libadwaita:1[vala]
	pantheon-base/switchboard
	sys-apps/accountsservice[vala]
	sys-auth/polkit
"
RDEPEND="${DEPEND}"
