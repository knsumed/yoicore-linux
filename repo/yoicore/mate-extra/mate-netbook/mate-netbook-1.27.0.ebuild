# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools gnome2-utils xdg

DESCRIPTION="A simple window management tool"
HOMEPAGE="https://github.com/mate-desktop/mate-netbook"
SRC_URI="
	https://github.com/mate-desktop/mate-netbook/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-accessibility/at-spi2-core:2
	dev-libs/glib:2
	mate-base/mate-panel
	x11-libs/cairo
	x11-libs/gdk-pixbuf:2
	x11-libs/gtk+:3
	x11-libs/libX11
	x11-libs/libfakekey
	x11-libs/libwnck:3
	x11-libs/pango
"
RDEPEND="${DEPEND}"
BDEPEND="
	mate-base/mate-common
	virtual/pkgconfig
"

src_prepare() {
	default
	eautoreconf
}

pkg_postinst() {
	xdg_pkg_postinst
	gnome2_schemas_update
}

pkg_postrm() {
	xdg_pkg_postrm
	gnome2_schemas_update
}
