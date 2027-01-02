# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="C library to talk to i3 and sway"
HOMEPAGE="https://github.com/altdesktop/i3ipc-glib"
SRC_URI="https://github.com/altdesktop/i3ipc-glib/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	dev-libs/gobject-introspection:=
	dev-libs/json-glib
	x11-libs/libxcb:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-util/glib-utils
	virtual/pkgconfig
"
