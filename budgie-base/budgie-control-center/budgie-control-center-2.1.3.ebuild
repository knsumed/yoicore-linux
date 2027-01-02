# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit gnome2-utils meson xdg

GVC_COMMIT="d2442f455844e5292cb4a74ffc66ecc8d7595a9f"

DESCRIPTION="Settings application of the Budgie desktop"
HOMEPAGE="https://github.com/BuddiesOfBudgie/budgie-control-center"
SRC_URI="
	https://github.com/BuddiesOfBudgie/${PN}/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	https://gitlab.gnome.org/GNOME/libgnome-volume-control/-/archive/${GVC_COMMIT}/libgnome-volume-control-${GVC_COMMIT}.tar.gz
"

LICENSE="GPL-2+ LGPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-crypt/gcr:0=[gtk]
	app-crypt/libsecret
	app-crypt/mit-krb5
	app-i18n/ibus
	dev-libs/glib:2
	dev-libs/libgudev:=
	dev-libs/libpwquality
	dev-libs/libxml2:2=
	gnome-base/gnome-desktop:3=
	gnome-base/gnome-settings-daemon
	gnome-base/gsettings-desktop-schemas
	gnome-base/libgtop:2=
	gui-libs/libhandy:1
	media-libs/fontconfig
	media-libs/gsound
	media-libs/libepoxy
	media-libs/libpulse[glib]
	net-fs/samba[client]
	net-libs/gnutls:=
	net-libs/libnma
	net-misc/modemmanager:=
	net-misc/networkmanager[modemmanager]
	net-print/cups
	sys-apps/accountsservice
	sys-auth/polkit
	sys-fs/udisks:2
	sys-power/upower:=
	x11-libs/cairo
	x11-libs/colord-gtk:=
	x11-libs/gdk-pixbuf:2
	x11-libs/gtk+:3[X,wayland]
	x11-libs/libX11
	x11-libs/libXi
	x11-misc/colord:=
"
RDEPEND="
	${DEPEND}
	gnome-extra/tecla
	net-print/cups-pk-helper
"
BDEPEND="
	dev-util/gdbus-codegen
	dev-util/glib-utils
	gnome-extra/tecla
	sys-devel/gettext
	virtual/pkgconfig
"

src_prepare() {
	default
	rmdir subprojects/gvc || die
	mv "${WORKDIR}/libgnome-volume-control-${GVC_COMMIT}" subprojects/gvc || die
}

src_configure() {
	local emesonargs=( -Dwayland=true )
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
