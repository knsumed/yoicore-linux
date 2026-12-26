# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit pantheon

DESCRIPTION="Settings and background tasks of the Pantheon desktop"

LICENSE="GPL-3"
KEYWORDS="amd64"

DEPEND="
	app-misc/geoclue:2.0
	>=dev-libs/granite-7.8
	dev-libs/packagekit-glib2
	gui-libs/gtk:4
	media-libs/gexiv2:0[vala]
	sys-apps/accountsservice[vala]
	sys-apps/dbus
	sys-apps/fwupd[introspection]
	x11-libs/gdk-pixbuf:2
"
RDEPEND="
	${DEPEND}
	gnome-base/gnome-settings-daemon
"

src_configure() {
	local emesonargs=(
		-Dubuntu_drivers=false
		-Dsystemdsystemunitdir=no
		-Dsystemduserunitdir=no
	)
	meson_src_configure
}
