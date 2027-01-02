# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PANTHEON_REPO="pantheon-agent-polkit"

inherit pantheon

DESCRIPTION="PolicyKit agent of the Pantheon desktop"

LICENSE="GPL-3"
KEYWORDS="amd64"

DEPEND="
	app-crypt/gcr:4=[vala]
	>=dev-libs/granite-7.8
	gui-libs/gtk:4
	gui-libs/libadwaita:1[vala]
	sys-auth/polkit
	x11-libs/pantheon-wayland
"
RDEPEND="${DEPEND}"

src_configure() {
	local emesonargs=( -Dsystemduserunitdir=no )
	meson_src_configure
}
