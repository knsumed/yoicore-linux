# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson vala

DESCRIPTION="GObject-based XML parser and writer library"
HOMEPAGE="https://gitlab.gnome.org/GNOME/gxml"
SRC_URI="
	https://gitlab.gnome.org/GNOME/gxml/-/archive/${PV}/gxml-${PV}.tar.bz2 -> ${P}.tar.bz2
"

LICENSE="LGPL-2.1+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	dev-libs/libgee:0.8
	dev-libs/libxml2
"
RDEPEND="${DEPEND}"
BDEPEND="
	$(vala_depend)
	dev-libs/gobject-introspection
	virtual/pkgconfig
"

src_prepare() {
	default
	vala_setup
}
