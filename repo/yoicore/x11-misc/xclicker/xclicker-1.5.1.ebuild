# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop meson xdg

DESCRIPTION="Automatic mouse clicker for X11"
HOMEPAGE="https://xclicker.xyz"
SRC_URI="
	https://github.com/robiot/xclicker/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	x11-libs/gtk+:3
	x11-libs/libX11
	x11-libs/libXi
	x11-libs/libXtst
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-util/glib-utils
	virtual/pkgconfig
"

src_install() {
	# upstream installs with sudo from the Makefile
	dobin "${BUILD_DIR}"/src/xclicker
	domenu assets/xclicker.desktop
	newicon assets/icon.png xclicker.png
	einstalldocs
}
