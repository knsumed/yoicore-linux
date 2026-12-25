# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_14 )

inherit gnome2-utils meson python-single-r1 xdg

DESCRIPTION="Simple application to provide time control for over-the-board chess games"
HOMEPAGE="https://apps.gnome.org/Chessclock"
SRC_URI="
	https://gitlab.gnome.org/World/chess-clock/-/archive/v${PV}-currently-unsigned/chess-clock-v${PV}-currently-unsigned.tar.bz2 -> ${P}.tar.bz2
"
S="${WORKDIR}/chess-clock-v${PV}-currently-unsigned"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	gui-libs/gtk:4
	gui-libs/libadwaita:1
	media-libs/gsound
"
RDEPEND="
	${DEPEND}
	$(python_gen_cond_dep '
		dev-python/pygobject:3[${PYTHON_USEDEP}]
	')
	${PYTHON_DEPS}
"
BDEPEND="
	${PYTHON_DEPS}
	dev-libs/appstream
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
