# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit pantheon

DESCRIPTION="Dock of the Pantheon desktop"

LICENSE="GPL-3+"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	>=dev-libs/granite-7.8
	dev-libs/wayland
	gnome-base/gnome-desktop:4=
	gui-libs/gtk:4[wayland]
	gui-libs/libadwaita:1[vala]
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-util/wayland-scanner
"
