# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit gnome2-utils meson xdg

DESCRIPTION="Image viewer of Linux Mint"
HOMEPAGE="https://github.com/linuxmint/xviewer"
SRC_URI="
	https://github.com/linuxmint/xviewer/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	dev-libs/gobject-introspection:=
	dev-libs/libpeas:0
	gnome-base/librsvg:2
	gnome-extra/cinnamon-desktop:=
	media-libs/exempi:2=
	media-libs/lcms:2
	media-libs/libexif
	media-libs/libjpeg-turbo:=
	sys-libs/zlib:=
	x11-libs/gdk-pixbuf:2
	x11-libs/gtk+:3
	x11-libs/libX11
	x11-libs/xapp
"
RDEPEND="${DEPEND}"
BDEPEND="
	app-text/yelp-tools
	dev-util/glib-utils
	sys-devel/gettext
	virtual/pkgconfig
"

src_configure() {
	local emesonargs=(
		-Ddocs=false
	)
	meson_src_configure
}

pkg_postinst() {
	xdg_pkg_postinst
	gnome2_schemas_update
}

pkg_postrm() {
	xdg_pkg_postrm
	gnome2_schemas_update
}
