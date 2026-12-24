# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

GUILE_COMPAT=( 3-0 )

inherit gnome2-utils guile-single meson xdg

DESCRIPTION="Collection of patience card games written in Guile Scheme"
HOMEPAGE="https://wiki.gnome.org/Apps/Aisleriot"
SRC_URI="
	https://gitlab.gnome.org/GNOME/aisleriot/-/archive/${PV}/aisleriot-${PV}.tar.bz2
"

LICENSE="GPL-3+ LGPL-3+ FDL-1.1+ FDL-1.3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	${GUILE_DEPS}
	dev-libs/glib:2
	gnome-base/librsvg:2
	media-libs/libcanberra-gtk3
	x11-libs/cairo
	x11-libs/gtk+:3
"
RDEPEND="${DEPEND}"
BDEPEND="
	app-text/yelp-tools
	dev-util/desktop-file-utils
	dev-util/glib-utils
	sys-devel/gettext
	virtual/pkgconfig
"

REQUIRED_USE="${GUILE_REQUIRED_USE}"

src_configure() {
	local emesonargs=(
		-Dguile=3.0
		-Dtheme_kde=false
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
