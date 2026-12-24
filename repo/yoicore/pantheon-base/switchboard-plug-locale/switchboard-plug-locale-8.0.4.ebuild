# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PANTHEON_REPO="settings-locale"

inherit pantheon

DESCRIPTION="Language and region page for Switchboard"

LICENSE="GPL-3"
KEYWORDS="amd64"

DEPEND="
	app-i18n/ibus[vala]
	dev-libs/glib:2
	>=dev-libs/granite-7.8
	gnome-base/gnome-desktop:4=
	gui-libs/gtk:4
	gui-libs/libadwaita:1[vala]
	pantheon-base/switchboard
	sys-apps/accountsservice[vala]
	sys-auth/polkit
"
RDEPEND="${DEPEND}"
