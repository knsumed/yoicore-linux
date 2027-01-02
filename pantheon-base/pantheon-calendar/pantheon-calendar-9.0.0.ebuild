# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit pantheon

DESCRIPTION="Calendar of the Pantheon desktop"

LICENSE="GPL-3"
KEYWORDS="amd64"

DEPEND="
	app-misc/geoclue:2.0
	dev-libs/folks:=
	>=dev-libs/granite-7.8
	dev-libs/libgee:0.8=
	dev-libs/libical:=[glib,vala]
	dev-libs/libportal:=[gtk,vala]
	gnome-extra/evolution-data-server:=[gtk,vala]
	gui-libs/gtk:4
	gui-libs/libadwaita:1[vala]
	media-libs/libshumate:=[vala]
	sci-geosciences/geocode-glib:2
"
RDEPEND="${DEPEND}"
