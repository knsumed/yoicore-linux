# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit pantheon

DESCRIPTION="Window manager and compositor of the Pantheon desktop"

LICENSE="GPL-3"
KEYWORDS="amd64"

DEPEND="
	app-accessibility/at-spi2-core:2
	app-i18n/ibus[vala]
	dev-db/sqlite:3
	dev-libs/glib:2
	>=dev-libs/granite-7.8
	dev-libs/json-glib
	dev-libs/libgee:0.8=
	dev-libs/wayland
	gnome-base/gnome-desktop:4=
	gui-libs/gtk:4
	x11-libs/gdk-pixbuf:2
	x11-libs/libXext
	x11-wm/mutter:=[introspection]
"
RDEPEND="
	${DEPEND}
	gnome-base/gsettings-desktop-schemas
"
BDEPEND="
	dev-util/wayland-scanner
"

src_configure() {
	local emesonargs=( -Dsystemd=false )
	meson_src_configure
}
