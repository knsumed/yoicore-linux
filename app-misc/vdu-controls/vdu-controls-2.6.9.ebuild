# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_SINGLE_IMPL=1
DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_{12..14} )

inherit desktop distutils-r1 xdg

DESCRIPTION="Panel for the brightness, contrast and other settings of monitors"
HOMEPAGE="https://github.com/digitaltrails/vdu_controls"
SRC_URI="
	https://github.com/digitaltrails/vdu_controls/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/vdu_controls-${PV}"

LICENSE="CC-BY-4.0 GPL-3+ LGPL-3+"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	$(python_gen_cond_dep '
		dev-python/pyqt6[${PYTHON_USEDEP},dbus,gui,svg,widgets]
		dev-python/pyserial[${PYTHON_USEDEP}]
		dev-python/pyudev[${PYTHON_USEDEP}]
	')
	app-misc/ddcutil
"

src_prepare() {
	# upstream's wheel lacks the icons and the help text
	echo "graft src/vdu_controls/resources" >> MANIFEST.in || die
	distutils-r1_src_prepare
}

src_install() {
	distutils-r1_src_install
	domenu vdu_controls.desktop
	doicon -s scalable src/vdu_controls/resources/icons/app/vdu_controls.svg
	insinto /usr/share/vdu_controls/translations
	doins translations/*.ts
}
