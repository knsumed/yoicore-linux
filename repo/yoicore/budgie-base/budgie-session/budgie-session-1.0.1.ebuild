# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson xdg

DESCRIPTION="Session manager of the Budgie desktop"
HOMEPAGE="https://github.com/BuddiesOfBudgie/budgie-session"
SRC_URI="https://github.com/BuddiesOfBudgie/${PN}/releases/download/v${PV}/${PN}-v${PV}.tar.xz"
S="${WORKDIR}/${PN}-${PV}"

LICENSE="GPL-2+ LGPL-2+ FDL-1.1+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	>=dev-libs/glib-2.46:2
	dev-libs/json-glib
	dev-libs/wayland
	gnome-base/gnome-desktop:3=
	media-libs/libepoxy
	media-libs/libglvnd[X]
	sys-auth/elogind
	x11-libs/gtk+:3
	x11-libs/libICE
	x11-libs/libSM
	x11-libs/libX11
	x11-libs/libXcomposite
	x11-libs/xtrans
"
RDEPEND="
	${DEPEND}
	sys-apps/dbus[elogind]
"
BDEPEND="
	app-text/docbook-xsl-stylesheets
	dev-libs/libxslt
	dev-util/glib-utils
	sys-devel/gettext
	virtual/pkgconfig
"

src_prepare() {
	default
	# yoiCore: elogind ships the same sd-login and sd-daemon interfaces.
	sed -i "s/dependency('libsystemd'/dependency('libelogind'/" meson.build || die
}

src_configure() {
	local emesonargs=(
		-Dsystemd_journal=false
		-Dsystemduserunitdir=/usr/lib/systemd/user
	)
	meson_src_configure
}
