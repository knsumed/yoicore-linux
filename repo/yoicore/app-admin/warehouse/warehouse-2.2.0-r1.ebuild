# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_14 )

inherit gnome2-utils meson python-single-r1 xdg

DESCRIPTION="Versatile toolbox for viewing Flatpak info, managing user data, and batch managing installed Flatpaks"
HOMEPAGE="https://github.com/flattool/warehouse"
SRC_URI="
	https://github.com/flattool/warehouse/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	gui-libs/gtk:4
	gui-libs/libadwaita:1
	sys-apps/flatpak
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
	dev-util/blueprint-compiler
	virtual/pkgconfig
"

REQUIRED_USE="${PYTHON_REQUIRED_USE}"

src_prepare() {
	default
	# yoiCore: written for its own Flatpak; here it runs on the host itself.
	grep -rlZE 'flatpak-spawn|/run/host/' src | xargs -0 sed -i \
		-e 's/"flatpak-spawn", "--host"\(, \)\?//' \
		-e '/^[[:space:]]*"flatpak-spawn",$/d' -e '/^[[:space:]]*"--host",$/d' \
		-e 's:/run/host/etc/:/etc/:' || die
	! grep -rE 'flatpak-spawn|"--host"|/run/host' src || die
}

src_install() {
	meson_src_install
	python_fix_shebang "${ED}"/usr/bin
	python_optimize
	# yoiCore: meson leaves it executable for root only.
	fperms 0755 /usr/bin/warehouse
}

pkg_postinst() {
	xdg_pkg_postinst
	gnome2_schemas_update
}

pkg_postrm() {
	xdg_pkg_postrm
	gnome2_schemas_update
}
