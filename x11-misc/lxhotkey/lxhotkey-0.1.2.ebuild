# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools xdg

DESCRIPTION="Keyboard shortcuts configurator (part of LXDE)"
HOMEPAGE="https://github.com/lxde/lxhotkey"
SRC_URI="
	https://github.com/lxde/lxhotkey/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	dev-libs/libunistring
	x11-libs/gtk+:3
	x11-libs/libX11
	x11-libs/libfm-extra
	x11-libs/libfm:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-util/intltool
	virtual/pkgconfig
"

src_prepare() {
	default
	eautoreconf
}

src_configure() {
	econf --with-gtk=3
}
