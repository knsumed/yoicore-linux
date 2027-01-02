# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit gnome2-utils meson xdg

DESCRIPTION="Todo application for those who prefer simplicity"
HOMEPAGE="https://apps.gnome.org/List"
SRC_URI="
	https://github.com/mrvladus/Errands/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/Errands-${PV}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-crypt/libsecret
	dev-libs/glib:2
	dev-libs/json-glib
	dev-libs/libical
	dev-libs/libportal[gtk]
	gnome-extra/evolution-data-server
	gui-libs/gtk:4
	gui-libs/gtksourceview:5
	gui-libs/libadwaita:1
	net-libs/gnome-online-accounts
	net-libs/libsoup:3.0
	x11-libs/cairo
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-util/blueprint-compiler
	virtual/pkgconfig
"

pkg_postinst() {
	xdg_pkg_postinst
	gnome2_schemas_update
}

pkg_postrm() {
	xdg_pkg_postrm
	gnome2_schemas_update
}
