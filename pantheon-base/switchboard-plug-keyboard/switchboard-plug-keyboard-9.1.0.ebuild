# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PANTHEON_REPO="settings-keyboard"

inherit pantheon

DESCRIPTION="Keyboard page for Switchboard"

LICENSE="GPL-2"
KEYWORDS="amd64"

DEPEND="
	app-i18n/ibus[vala]
	>=dev-libs/granite-7.8
	dev-libs/libxml2:2=
	gui-libs/gtk:4
	gui-libs/libadwaita:1[vala]
	pantheon-base/switchboard
	x11-misc/xkeyboard-config
"
RDEPEND="
	${DEPEND}
	pantheon-base/gala
"
