# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..14} )

inherit meson python-single-r1 xdg

DESCRIPTION="Simple launcher for Windows games with UMU-Launcher"
HOMEPAGE="https://github.com/Faugus/faugus-launcher"
SRC_URI="
	https://github.com/Faugus/faugus-launcher/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	$(python_gen_cond_dep '
		dev-python/pygobject:3[${PYTHON_USEDEP}]
		dev-python/requests[${PYTHON_USEDEP}]
		dev-python/vdf[${PYTHON_USEDEP}]
	')
	${PYTHON_DEPS}
	dev-libs/libmanette
	games-util/umu-launcher
	gui-libs/gtk:4[introspection]
	gui-libs/libadwaita:1[introspection]
	media-libs/graphene[introspection]
	net-libs/webkit-gtk:6[introspection]
	x11-libs/gdk-pixbuf:2[introspection]
"
BDEPEND="
	${PYTHON_DEPS}
	sys-devel/gettext
"

REQUIRED_USE="${PYTHON_REQUIRED_USE}"

src_install() {
	meson_src_install
	python_optimize
	rm -r "${ED}"/usr/share/licenses || die
}
