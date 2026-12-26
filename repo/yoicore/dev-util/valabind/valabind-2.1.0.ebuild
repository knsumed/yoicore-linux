# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson vala

DESCRIPTION="Create bindings from vapi to nodejs, python, swig, c++"
HOMEPAGE="https://github.com/radare/valabind"
SRC_URI="
	https://github.com/radare/valabind/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-lang/swig
	dev-lang/vala
	dev-libs/glib:2
"
RDEPEND="${DEPEND}"
BDEPEND="
	$(vala_depend)
	virtual/pkgconfig
"

src_configure() {
	vala_setup
	meson_src_configure
}
