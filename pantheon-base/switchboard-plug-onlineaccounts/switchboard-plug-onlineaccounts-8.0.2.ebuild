# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PANTHEON_REPO="settings-onlineaccounts"

inherit pantheon

DESCRIPTION="Online accounts page for Switchboard"

LICENSE="GPL-3"
KEYWORDS="amd64"

DEPEND="
	>=dev-libs/granite-7.8
	gnome-extra/evolution-data-server:=[vala]
	gui-libs/gtk:4
	gui-libs/libadwaita:1[vala]
	pantheon-base/switchboard
"
RDEPEND="${DEPEND}"
