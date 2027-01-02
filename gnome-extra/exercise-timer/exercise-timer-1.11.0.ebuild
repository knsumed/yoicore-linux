# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit gnome2-utils meson vala xdg

DESCRIPTION="Timer app for high intensity interval training"
HOMEPAGE="https://apps.gnome.org/Hiit"
SRC_URI="
	https://gitlab.gnome.org/World/exercise-timer/-/archive/v${PV}/exercise-timer-v${PV}.tar.bz2 -> ${P}.tar.bz2
"
S="${WORKDIR}/exercise-timer-v${PV}"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	dev-libs/json-glib
	gui-libs/gtk:4
	gui-libs/libadwaita:1
	x11-libs/cairo
"
RDEPEND="${DEPEND}"
BDEPEND="
	$(vala_depend)
	dev-libs/appstream
	dev-util/blueprint-compiler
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
