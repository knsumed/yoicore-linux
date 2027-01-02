# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit gnome2-utils meson vala xdg

DESCRIPTION="Get psychic answers from this fortune teller"
HOMEPAGE="https://apps.gnome.org/Clairvoyant"
SRC_URI="
	https://github.com/cassidyjames/clairvoyant/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	gui-libs/gtk:4
	gui-libs/libadwaita:1
"
RDEPEND="${DEPEND}"
BDEPEND="
	$(vala_depend)
	dev-libs/appstream
	virtual/pkgconfig
"

src_prepare() {
	default
	# compiles the schemas of the running system; pkg_postinst does it
	sed -i '/post_install.py/d' meson.build || die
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
