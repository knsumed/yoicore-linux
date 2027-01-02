# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PANTHEON_REPO="panel-keyboard"
# GTK 4 version, not tagged yet.
PANTHEON_COMMIT="6e392db6865b75adaaa1fe8ef663f34460035398"

inherit pantheon

DESCRIPTION="Keyboard indicator for Wingpanel"

LICENSE="GPL-3"
KEYWORDS="amd64"

DEPEND="
	app-i18n/ibus[vala]
	>=dev-libs/granite-7.8
	dev-libs/libxml2:2=
	gui-libs/gtk:4
	pantheon-base/wingpanel
	x11-misc/xkeyboard-config
"
RDEPEND="${DEPEND}"
