# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit gnome2-utils meson vala xdg

DESCRIPTION="Pomodoro timer for the desktop, formerly gnome-pomodoro"
HOMEPAGE="https://gnomepomodoro.org"
SRC_URI="
	https://github.com/focustimerhq/FocusTimer/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/FocusTimer-${PV}"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	>=dev-libs/glib-2.50:2
	>=dev-libs/gom-0.5.0
	>=dev-libs/json-glib-1.6.2
	>=gui-libs/gtk-4.18:4[X,introspection,wayland]
	>=gui-libs/libadwaita-1.7.0:1
	dev-db/sqlite:3
	dev-libs/gobject-introspection
	dev-libs/libpeas:2
	dev-libs/wayland
	gui-libs/gtk4-layer-shell
	media-libs/graphene
	media-libs/gstreamer:1.0
"
RDEPEND="${DEPEND}"
BDEPEND="
	$(vala_depend)
	dev-util/glib-utils
	dev-util/wayland-scanner
	sys-devel/gettext
	virtual/pkgconfig
"

src_prepare() {
	default
	vala_setup
}

pkg_postinst() {
	xdg_pkg_postinst
	gnome2_schemas_update
}

pkg_postrm() {
	xdg_pkg_postrm
	gnome2_schemas_update
}
