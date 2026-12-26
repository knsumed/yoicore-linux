# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools

DESCRIPTION="Tools and bindings for kernel input event device emulation and data capture and replay"
HOMEPAGE="https://www.freedesktop.org/wiki/Evemu"
SRC_URI="
	https://www.freedesktop.org/software/evemu/evemu-${PV}.tar.xz
"

LICENSE="GPL-3 LGPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/libevdev
"
RDEPEND="${DEPEND}"
BDEPEND="
	app-text/asciidoc
	app-text/xmlto
	virtual/pkgconfig
"

src_prepare() {
	default
	eautoreconf
}

src_configure() {
	econf --disable-python-bindings
}
