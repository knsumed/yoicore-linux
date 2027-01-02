# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_14 )

inherit meson python-single-r1

DESCRIPTION="Jack desktop mixer application"
HOMEPAGE="https://github.com/jack-mixer/jack_mixer"
SRC_URI="
	https://github.com/jack-mixer/jack_mixer/archive/refs/tags/release-${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/jack_mixer-release-${PV}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	dev-libs/gobject-introspection
	virtual/jack
"
RDEPEND="
	${DEPEND}
	$(python_gen_cond_dep '
		dev-python/platformdirs[${PYTHON_USEDEP}]
		dev-python/pycairo[${PYTHON_USEDEP}]
		dev-python/pygobject:3[${PYTHON_USEDEP}]
	')
	${PYTHON_DEPS}
"
BDEPEND="
	$(python_gen_cond_dep '
		dev-python/docutils[${PYTHON_USEDEP}]
	')
	${PYTHON_DEPS}
	dev-python/cython
	virtual/pkgconfig
"

REQUIRED_USE="${PYTHON_REQUIRED_USE}"

src_install() {
	meson_src_install
	python_fix_shebang "${ED}"/usr/bin
	python_optimize
}
