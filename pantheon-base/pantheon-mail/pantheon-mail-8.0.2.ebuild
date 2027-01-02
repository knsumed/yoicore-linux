# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit pantheon

DESCRIPTION="Mail client of the Pantheon desktop"

LICENSE="GPL-3+"
KEYWORDS="amd64"

DEPEND="
	dev-libs/folks:=
	dev-libs/granite6
	dev-libs/libgee:0.8=
	dev-libs/libportal:=[gtk,vala]
	gnome-extra/evolution-data-server:=[gtk,vala]
	gui-libs/libhandy:1[vala]
	net-libs/webkit-gtk:4.1=
"
RDEPEND="${DEPEND}"
