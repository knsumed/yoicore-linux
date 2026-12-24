# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit gnome2-utils meson xdg

DESCRIPTION="Document viewer of Linux Mint for PDF, PostScript, DjVu, XPS and comics"
HOMEPAGE="https://github.com/linuxmint/xreader"
SRC_URI="
	https://github.com/linuxmint/xreader/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-2+ LGPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-accessibility/at-spi2-core:2
	app-arch/libarchive:=
	app-crypt/libsecret
	app-text/djvu:=
	app-text/libgxps:=
	app-text/libspectre:=
	app-text/poppler:=[cairo]
	dev-libs/glib:2
	dev-libs/libxml2:=
	media-libs/tiff:=
	sys-libs/zlib:=
	x11-libs/cairo
	x11-libs/gdk-pixbuf:2
	x11-libs/gtk+:3
	x11-libs/libICE
	x11-libs/libSM
	x11-libs/xapp
"
RDEPEND="${DEPEND}"
BDEPEND="
	app-text/yelp-tools
	dev-util/glib-utils
	dev-util/intltool
	sys-devel/gettext
	virtual/pkgconfig
"

src_configure() {
	local emesonargs=(
		-Dcomics=true
		-Ddjvu=true
		-Dpixbuf=true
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
