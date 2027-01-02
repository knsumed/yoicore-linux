# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson xdg

DESCRIPTION="Display graphical dialog boxes from shell scripts"
HOMEPAGE="https://github.com/xapp-project/xenity"
SRC_URI="
	https://github.com/xapp-project/xenity/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="LGPL-2.1+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	x11-libs/gdk-pixbuf:2
	x11-libs/gtk+:3
	x11-libs/libX11
	x11-libs/pango
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
