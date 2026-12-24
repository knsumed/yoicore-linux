# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PANTHEON_REPO="granite"

inherit pantheon

DESCRIPTION="GTK 3 version of the elementary OS application library"

LICENSE="LGPL-3+"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	dev-libs/libgee:0.8=[introspection]
	x11-libs/gtk+:3[introspection]
"
RDEPEND="${DEPEND}"
BDEPEND="dev-libs/gobject-introspection"

src_prepare() {
	pantheon_src_prepare
	sed -i "/^subdir('demo')/d" meson.build || die
}
