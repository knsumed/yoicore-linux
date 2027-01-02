# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="SVG and MathML rendering library"
HOMEPAGE="https://github.com/LasemProject/lasem"
SRC_URI="
	https://github.com/LasemProject/lasem/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="LGPL-2.1+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	dev-libs/libxml2
	x11-libs/cairo
	x11-libs/gdk-pixbuf:2
	x11-libs/pango
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-libs/gobject-introspection
	dev-util/glib-utils
	virtual/pkgconfig
"
