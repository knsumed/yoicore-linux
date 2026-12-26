# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit pantheon

DESCRIPTION="Bluetooth file transfers and pairing dialogs for Pantheon"

LICENSE="GPL-3+"
KEYWORDS="amd64"

DEPEND="
	>=dev-libs/granite-7.8
	gui-libs/gtk:4
"
RDEPEND="
	${DEPEND}
	net-wireless/bluez
"

PATCHES=( "${FILESDIR}"/${P}-no-adapter-is-not-off.patch )

src_configure() {
	local emesonargs=( -Dsystemduserunitdir=no )
	meson_src_configure
}
