# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit gnome2-utils meson xdg

DESCRIPTION="LAN messenger and file sender, an IP Messenger client"
HOMEPAGE="https://github.com/iptux-src/iptux"
SRC_URI="
	https://github.com/iptux-src/iptux/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-cpp/gflags
	dev-cpp/glog
	dev-libs/glib:2
	dev-libs/jsoncpp:=
	dev-libs/libayatana-appindicator
	dev-libs/libsigc++:2
	x11-libs/gdk-pixbuf:2
	x11-libs/gtk+:3
	x11-libs/pango
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-libs/appstream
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
