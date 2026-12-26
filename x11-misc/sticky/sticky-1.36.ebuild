# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_14 )

inherit gnome2-utils meson python-single-r1 xdg

DESCRIPTION="Sticky notes app for the Linux desktop"
HOMEPAGE="https://github.com/linuxmint/sticky"
SRC_URI="
	https://github.com/linuxmint/sticky/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-text/gspell
	dev-libs/glib:2
	x11-libs/gtk+:3
	x11-libs/pango
	x11-libs/xapp
"
RDEPEND="
	${DEPEND}
	$(python_gen_cond_dep '
		dev-python/pygobject:3[${PYTHON_USEDEP}]
		dev-python/python3-xapp[${PYTHON_USEDEP}]
	')
	${PYTHON_DEPS}
"
BDEPEND="
	${PYTHON_DEPS}
	virtual/pkgconfig
"

REQUIRED_USE="${PYTHON_REQUIRED_USE}"

src_install() {
	meson_src_install
	python_fix_shebang "${ED}"/usr/lib/sticky
	python_optimize "${ED}"/usr/lib/sticky
}

pkg_postinst() {
	xdg_pkg_postinst
	gnome2_schemas_update
}

pkg_postrm() {
	xdg_pkg_postrm
	gnome2_schemas_update
}
