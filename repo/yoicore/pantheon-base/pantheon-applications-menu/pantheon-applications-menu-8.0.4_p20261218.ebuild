# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# GTK 4 version, not tagged yet.
PANTHEON_COMMIT="31fb53c8a1f3e81cec4fcb74bbbe3d8c4423c873"

inherit pantheon

DESCRIPTION="Application launcher of the Pantheon desktop"

LICENSE="GPL-3"
KEYWORDS="amd64"

DEPEND="
	>=dev-libs/granite-7.8
	dev-libs/json-glib
	dev-libs/libgee:0.8=
	gui-libs/gtk:4
	gui-libs/libadwaita:1[vala]
	pantheon-base/switchboard
	pantheon-base/wingpanel
"
RDEPEND="${DEPEND}"

src_configure() {
	local emesonargs=( -Dwith-zeitgeist=false )
	meson_src_configure
}
