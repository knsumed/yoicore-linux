# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake xdg

DESCRIPTION="Tabbed terminal emulator based on VTE"
HOMEPAGE="https://github.com/realh/roxterm"
SRC_URI="https://github.com/realh/roxterm/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-2 LGPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/dbus-glib
	dev-libs/glib:2
	dev-libs/libpcre2:=
	sys-apps/dbus
	x11-libs/gtk+:3
	x11-libs/vte:2.91
"
RDEPEND="${DEPEND}"
BDEPEND="
	app-text/docbook-xsl-stylesheets
	app-text/po4a
	dev-libs/libxslt
	sys-devel/gettext
	virtual/pkgconfig
"
