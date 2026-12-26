# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PANTHEON_REPO="pantheon-wayland"

inherit pantheon

DESCRIPTION="Wayland integration library of the Pantheon desktop"

LICENSE="LGPL-3"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	dev-libs/wayland
	gui-libs/gtk:4[wayland]
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-libs/gobject-introspection
	dev-util/wayland-scanner
"
