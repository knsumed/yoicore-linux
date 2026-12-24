# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit pantheon

DESCRIPTION="Captive portal login window"

LICENSE="GPL-3+"
KEYWORDS="amd64"

DEPEND="
	app-crypt/gcr:4=[vala]
	>=dev-libs/granite-7.8
	gui-libs/gtk:4
	gui-libs/libadwaita:1[vala]
	net-libs/webkit-gtk:6=
"
RDEPEND="
	${DEPEND}
	net-misc/networkmanager
"
