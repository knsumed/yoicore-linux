# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit gnome2-utils meson vala xdg

DESCRIPTION="Font manager for GTK desktops"
HOMEPAGE="https://github.com/FontManager/font-manager"
SRC_URI="https://github.com/FontManager/font-manager/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-arch/libarchive:=
	dev-db/sqlite:3
	dev-libs/glib:2
	dev-libs/json-glib
	dev-libs/libxml2:2=
	gui-libs/gtk:4
	media-libs/fontconfig
	media-libs/freetype:2
	media-libs/harfbuzz:=
	x11-libs/pango
"
DEPEND="
	${RDEPEND}
"
BDEPEND="
	$(vala_depend)
	dev-util/desktop-file-utils
	sys-devel/gettext
	virtual/pkgconfig
"

src_prepare() {
	default
	vala_setup
	xdg_environment_reset
}

src_configure() {
	# The Google Fonts page needs webkit and the network: off.
	local emesonargs=( -Dwebkit=false -Dyelp-doc=false )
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
