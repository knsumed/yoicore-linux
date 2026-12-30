# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson vala

DESCRIPTION="Tools to look into and build Windows Installer files (.msi)"
HOMEPAGE="https://gitlab.gnome.org/GNOME/msitools"
SRC_URI="https://download.gnome.org/sources/${PN}/${PV}/${P}.tar.xz"

LICENSE="GPL-2+ LGPL-2.1+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-arch/gcab[vala]
	dev-libs/glib:2
	dev-libs/libxml2:2=
	gnome-extra/libgsf:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	$(vala_depend)
	dev-lang/perl
	dev-libs/gobject-introspection
	sys-devel/bison
	sys-devel/gettext
	virtual/pkgconfig
"

src_configure() {
	vala_setup
	meson_src_configure
}
