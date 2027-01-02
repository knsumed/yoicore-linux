# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="Thumbnailer for EPub and MOBI books"
HOMEPAGE="https://gitlab.gnome.org/GNOME/gnome-epub-thumbnailer"
SRC_URI="
	https://gitlab.gnome.org/GNOME/gnome-epub-thumbnailer/-/archive/${PV}/gnome-epub-thumbnailer-${PV}.tar.bz2 -> ${P}.tar.bz2
"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-arch/libarchive:=
	dev-libs/glib:2
	dev-libs/libxml2
	gnome-base/librsvg:2
	x11-libs/gdk-pixbuf:2
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
