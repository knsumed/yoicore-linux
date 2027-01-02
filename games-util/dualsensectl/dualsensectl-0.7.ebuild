# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson udev

DESCRIPTION="Control the lights and triggers of PlayStation 5 controllers"
HOMEPAGE="https://github.com/nowrep/dualsensectl"
SRC_URI="https://github.com/nowrep/dualsensectl/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/hidapi
	sys-apps/dbus
	virtual/libudev:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
