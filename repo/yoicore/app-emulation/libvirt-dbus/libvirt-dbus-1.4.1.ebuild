# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_14 )

inherit meson python-single-r1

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
	net-libs/libssh
	sys-apps/dbus
"
RDEPEND="
	${DEPEND}
	${PYTHON_DEPS}
"
BDEPEND="
	$(python_gen_cond_dep '
		dev-python/docutils[${PYTHON_USEDEP}]
	')
	${PYTHON_DEPS}
	virtual/pkgconfig
"

REQUIRED_USE="${PYTHON_REQUIRED_USE}"

src_install() {
	meson_src_install
	python_fix_shebang "${ED}"/usr/bin
	python_optimize
}
