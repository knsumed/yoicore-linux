# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake gnome2-utils xdg

DESCRIPTION="GTK application for TOTP and HOTP two-factor codes"
HOMEPAGE="https://github.com/paolostivanin/OTPClient"
SRC_URI="
	https://github.com/paolostivanin/OTPClient/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/OTPClient-${PV}"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	>=dev-libs/jansson-2.13:=
	>=dev-libs/libcotp-4.0.0:=
	>=dev-libs/libgcrypt-1.10.1:=
	>=media-libs/zxing-cpp-2.2.1:=
	app-crypt/libsecret
	dev-libs/glib:2
	dev-libs/protobuf-c:=
	dev-libs/zxcvbn-c
	gui-libs/gtk:4
	gui-libs/libadwaita:1
	media-libs/gst-plugins-base:1.0
	media-libs/gstreamer:1.0
	sys-apps/util-linux
	x11-libs/gdk-pixbuf:2
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-util/glib-utils
	sys-devel/gettext
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=(
		-DBUILD_TESTING=OFF
		-DPOST_INSTALL_CACHES=OFF
	)
	cmake_src_configure
}

pkg_postinst() {
	xdg_pkg_postinst
	gnome2_schemas_update
}

pkg_postrm() {
	xdg_pkg_postrm
	gnome2_schemas_update
}
