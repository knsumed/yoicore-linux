# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit pantheon

DESCRIPTION="Terminal emulator of the Pantheon desktop"

LICENSE="GPL-3"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	>=dev-libs/granite-7.8
	dev-libs/libgee:0.8=
	dev-libs/libpcre2:=
	gui-libs/gtk:4
	gui-libs/libadwaita:1[vala]
	gui-libs/vte:2.91-gtk4[vala]
"
RDEPEND="${DEPEND}"
