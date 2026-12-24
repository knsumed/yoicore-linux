# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit gnome2-utils meson vala xdg

DESCRIPTION="Desktop icons for the Budgie desktop"
HOMEPAGE="https://github.com/BuddiesOfBudgie/budgie-desktop-view"
SRC_URI="https://github.com/BuddiesOfBudgie/${PN}/releases/download/v${PV}/${PN}-v${PV}.tar.xz"
S="${WORKDIR}/${PN}-${PV}"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	gui-libs/gtk-layer-shell[vala]
	x11-libs/gtk+:3[wayland]
	xfce-base/libxfce4windowing:=[vala]
"
RDEPEND="${DEPEND}"
BDEPEND="
	$(vala_depend)
	dev-util/glib-utils
	dev-util/intltool
	sys-devel/gettext
	virtual/pkgconfig
"

src_prepare() {
	default
	vala_setup
}

pkg_postinst() {
	xdg_pkg_postinst
	gnome2_schemas_update
}

pkg_postrm() {
	xdg_pkg_postrm
	gnome2_schemas_update
}
