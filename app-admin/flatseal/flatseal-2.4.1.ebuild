# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit gnome2-utils meson xdg

DESCRIPTION="Manage the permissions of Flatpak applications"
HOMEPAGE="https://github.com/tchx84/Flatseal"
SRC_URI="https://github.com/tchx84/Flatseal/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Flatseal-${PV}"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-libs/appstream[introspection]
	dev-libs/gjs
	gui-libs/gtk:4[introspection]
	>=gui-libs/libadwaita-1.8:1[introspection]
	net-libs/webkit-gtk:6[introspection]
	sys-apps/flatpak[introspection]
"
DEPEND="
	${RDEPEND}
"
BDEPEND="
	dev-util/desktop-file-utils
	sys-devel/gettext
	virtual/pkgconfig
"

pkg_postinst() {
	xdg_pkg_postinst
	gnome2_schemas_update
}

pkg_postrm() {
	xdg_pkg_postrm
	gnome2_schemas_update
}
