# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit gnome2-utils meson vala xdg

DESCRIPTION="Keeps track of how much you are using the computer, and it reminds you to take regular breaks"
HOMEPAGE="https://wiki.gnome.org/Apps/BreakTimer"
SRC_URI="
	https://gitlab.gnome.org/GNOME/gnome-break-timer/-/archive/${PV}/gnome-break-timer-${PV}.tar.bz2 -> ${P}.tar.bz2
"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	dev-libs/json-glib
	gui-libs/gtk:4
	gui-libs/libadwaita:1
	media-libs/graphene
	media-libs/gsound
	x11-libs/cairo
"
RDEPEND="${DEPEND}"
BDEPEND="
	$(vala_depend)
	dev-util/blueprint-compiler
	virtual/pkgconfig
"

src_prepare() {
	default
	# the resources hold the metainfo file: it must exist before them
	sed -i "s/^        blueprints$/        blueprints, metainfo_file/" data/meson.build || die
	vala_setup
}

src_install() {
	meson_src_install
	# yoiCore: D-Bus starts only programs with a full path
	sed -i "s|^Exec=gnome|Exec=${EPREFIX}/usr/bin/gnome|" \
		"${ED}"/usr/share/dbus-1/services/*.service || die
}

pkg_postinst() {
	xdg_pkg_postinst
	gnome2_schemas_update
}

pkg_postrm() {
	xdg_pkg_postrm
	gnome2_schemas_update
}
