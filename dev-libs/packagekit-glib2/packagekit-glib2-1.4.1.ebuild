# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson vala

DESCRIPTION="Client library of the PackageKit D-Bus service"
HOMEPAGE="https://www.freedesktop.org/software/PackageKit/ https://github.com/PackageKit/PackageKit"
SRC_URI="https://github.com/PackageKit/PackageKit/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/PackageKit-${PV}"

LICENSE="LGPL-2.1+"
SLOT="0/18"
KEYWORDS="amd64"

DEPEND="dev-libs/glib:2"
RDEPEND="${DEPEND}"
BDEPEND="
	$(vala_depend)
	dev-libs/gobject-introspection
	sys-devel/gettext
	virtual/pkgconfig
"

src_prepare() {
	default
	vala_setup
	# yoiCore: library only. PackageKit has no backend for our binary packages
	# and a daemon without one would answer with invented updates.
	sed -i -e "/^subdir(/{/'lib'/!d}" \
		-e "/^\(sqlite3\|polkit\|jansson\|ply_client\)_dep = /d" meson.build || die
}

src_configure() {
	local emesonargs=(
		-Dbash_command_not_found=false
		-Dbash_completion=false
		-Dcron=false
		-Ddaemon_tests=false
		-Dgstreamer_plugin=false
		-Dgtk_module=false
		-Dman_pages=false
		-Doffline_update=false
		-Dpython_backend=false
		-Dsystemd=false
	)
	meson_src_configure
}
