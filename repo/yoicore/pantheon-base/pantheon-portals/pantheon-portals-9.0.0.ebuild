# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit pantheon

DESCRIPTION="XDG desktop portal backend of the Pantheon desktop"

LICENSE="GPL-3+"
KEYWORDS="amd64"

DEPEND="
	>=dev-libs/granite-7.8
	gui-libs/gtk:4[X,wayland]
	gui-libs/libadwaita:1[vala]
	sys-apps/accountsservice[vala]
	x11-libs/libX11
	x11-libs/pantheon-wayland
"
RDEPEND="
	${DEPEND}
	sys-apps/xdg-desktop-portal
"

src_prepare() {
	pantheon_src_prepare
	# yoiCore: only used to look up the unit directory, which is given below.
	sed -i "/^systemd_dep = /d" meson.build || die
}

src_configure() {
	local emesonargs=( -Dsystemduserunitdir=/usr/lib/systemd/user )
	meson_src_configure
}
