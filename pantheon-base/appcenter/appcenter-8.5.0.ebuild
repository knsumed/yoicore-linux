# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit pantheon

DESCRIPTION="Flatpak application store of elementary OS"

LICENSE="GPL-3+"
KEYWORDS="amd64"

DEPEND="
	dev-libs/appstream:=[vala]
	>=dev-libs/granite-7.8
	dev-libs/json-glib
	dev-libs/libgee:0.8=
	dev-libs/libportal:=[gtk,vala]
	dev-libs/libxml2:2=
	gui-libs/gtk:4
	gui-libs/libadwaita:1[vala]
	net-libs/libsoup:3.0[vala]
	sys-apps/dbus
	sys-apps/flatpak
	sys-auth/polkit
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-lang/sassc
"

src_configure() {
	local emesonargs=( -Dpayments=false )
	meson_src_configure
}
