# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit gnome2-utils meson vala xdg

DESCRIPTION="Design and export spring physics-based animations to use with libadwaita"
HOMEPAGE="https://apps.gnome.org/Elastic"
SRC_URI="
	https://gitlab.gnome.org/World/elastic/-/archive/${PV}/elastic-${PV}.tar.bz2 -> ${P}.tar.bz2
"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-libs/glib:2
	dev-libs/template-glib:=
	gui-libs/gtk:4
	gui-libs/gtksourceview:5
	gui-libs/libadwaita:1
"
DEPEND="
	${RDEPEND}
	dev-libs/template-glib[vala]
"
BDEPEND="
	$(vala_depend)
	dev-libs/appstream
	dev-util/blueprint-compiler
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
