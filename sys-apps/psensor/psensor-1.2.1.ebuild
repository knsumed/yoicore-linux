# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools gnome2-utils xdg

DESCRIPTION="Graphical hardware temperature monitoring application"
HOMEPAGE="https://gitlab.com/jeanfi/psensor"
SRC_URI="
	https://gitlab.com/jeanfi/psensor/-/archive/v${PV}/psensor-v${PV}.tar.bz2 -> ${P}.tar.bz2
"
S="${WORKDIR}/psensor-v${PV}"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	dev-libs/json-c:=
	dev-libs/libatasmart
	dev-libs/libayatana-appindicator
	gnome-base/libgtop:2=
	net-libs/libmicrohttpd:=
	net-misc/curl
	sys-apps/lm-sensors:=
	sys-fs/udisks:2
	x11-libs/cairo
	x11-libs/gtk+:3
	x11-libs/libX11
	x11-libs/libnotify
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_prepare() {
	default
	# libmicrohttpd 0.9.71 and later: the answers are an enum
	sed -i -e 's/^static int cbk_http_request/static enum MHD_Result cbk_http_request/' \
		src/server/server.c || die
	# clang wants the linker's option as such
	sed -i 's/ -export-dynamic/ -Wl,--export-dynamic/' src/Makefile.am || die
	eautoreconf
}

pkg_postinst() {
	xdg_pkg_postinst
	gnome2_schemas_update
}

pkg_postrm() {
	xdg_pkg_postrm
	gnome2_schemas_update
}
