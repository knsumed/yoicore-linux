# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit gnome2-utils meson xdg

DESCRIPTION="Image viewer and browser of Linux Mint, based on gThumb"
HOMEPAGE="https://github.com/linuxmint/pix"
SRC_URI="
	https://github.com/linuxmint/pix/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	>=x11-libs/xapp-2.5.0
	dev-libs/glib:2
	gnome-base/gsettings-desktop-schemas
	gnome-base/librsvg:2
	media-gfx/exiv2:=
	media-libs/gst-plugins-base:1.0
	media-libs/gstreamer:1.0
	media-libs/lcms:2
	media-libs/libheif:=
	media-libs/libjpeg-turbo:=
	media-libs/libjxl:=
	media-libs/libpng:=
	media-libs/libraw:=
	media-libs/libwebp:=
	media-libs/tiff:=
	sys-libs/zlib:=
	x11-libs/gtk+:3
	x11-libs/libX11
"
RDEPEND="${DEPEND}
	x11-themes/xapp-symbolic-icon-theme
"
BDEPEND="
	app-alternatives/lex
	app-alternatives/yacc
	dev-util/glib-utils
	dev-util/itstool
	sys-devel/gettext
	virtual/pkgconfig
"

src_configure() {
	local emesonargs=(
		-Dclutter=false
		-Dcolord=false
		-Dexiv2=true
		-Dgstreamer=true
		-Dlcms2=true
		-Dlibbrasero=false
		-Dlibchamplain=false
		-Dlibheif=true
		-Dlibjxl=true
		-Dlibraw=true
		-Dlibrsvg=true
		-Dlibtiff=true
		-Dlibwebp=true
		# needs libsoup 2.4, which is no longer maintained
		-Dwebservices=false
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
