# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_14 )

inherit gnome2-utils meson python-single-r1 xdg

DESCRIPTION="Convert your images into a picture made up of ASCII characters, using Artem"
HOMEPAGE="https://gitlab.gnome.org/World/Letterpress"
SRC_URI="
	https://gitlab.gnome.org/World/Letterpress/-/archive/${PV}/Letterpress-${PV}.tar.bz2 -> ${P}.tar.bz2
"
S="${WORKDIR}/Letterpress-${PV}"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-misc/artem
	dev-libs/glib:2
	gui-libs/gtk:4
	gui-libs/libadwaita:1
"
RDEPEND="
	${DEPEND}
	$(python_gen_cond_dep '
		dev-python/pillow[${PYTHON_USEDEP}]
		dev-python/pygobject:3[${PYTHON_USEDEP}]
	')
	${PYTHON_DEPS}
"
BDEPEND="
	${PYTHON_DEPS}
	dev-libs/appstream
	dev-util/blueprint-compiler
	virtual/pkgconfig
"

REQUIRED_USE="${PYTHON_REQUIRED_USE}"

src_install() {
	meson_src_install
	python_fix_shebang "${ED}"/usr/bin
	python_optimize
}

pkg_postinst() {
	xdg_pkg_postinst
	gnome2_schemas_update
}

pkg_postrm() {
	xdg_pkg_postrm
	gnome2_schemas_update
}
