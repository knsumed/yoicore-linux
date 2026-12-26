# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="Wrapper around libvirt API to provide a high-level object-oriented API better suited for dbus-based applications"
HOMEPAGE="https://libvirt.org/dbus.html"
SRC_URI="
	https://libvirt.org/sources/dbus/libvirt-dbus-${PV}.tar.xz
"

LICENSE="LGPL-2.1+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-emulation/libvirt-glib
	app-emulation/libvirt:=
	sys-apps/dbus
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-python/docutils
	virtual/pkgconfig
"

src_configure() {
	# there is no libvirtdbus account; the bus policy lets in root and the libvirt group only
	local emesonargs=( -Dinit_script=other -Dsystem_user=root )
	meson_src_configure
}
