# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit qmake-utils xdg

DESCRIPTION="Terminal emulator that imitates old cathode ray displays"
HOMEPAGE="https://github.com/Swordfish90/cool-retro-term"
SRC_URI="
	https://github.com/Swordfish90/cool-retro-term/archive/refs/tags/2.0.0-beta2.tar.gz -> ${P}.gh.tar.gz
	https://github.com/Swordfish90/qmltermwidget/archive/8913504fa2ebd220ebe7c680c32954e1b3c035c5.tar.gz -> qmltermwidget-8913504.gh.tar.gz
	https://github.com/KDAB/KDSingleApplication/archive/1848dd64e80e37326da4a22b2c1f45f2a1c4f231.tar.gz -> KDSingleApplication-1848dd6.gh.tar.gz
"
S="${WORKDIR}/cool-retro-term-2.0.0-beta2"

LICENSE="GPL-3+ GPL-2+ MIT"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-qt/qt5compat:6[qml]
	dev-qt/qtbase:6[gui,network,sql,sqlite,widgets]
	dev-qt/qtdeclarative:6
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-qt/qtshadertools:6
"

src_prepare() {
	# the submodules of this tag
	rmdir qmltermwidget KDSingleApplication || die
	mv "${WORKDIR}"/qmltermwidget-8913504* qmltermwidget || die
	mv "${WORKDIR}"/KDSingleApplication-1848dd6* KDSingleApplication || die
	default
}

src_configure() {
	eqmake6 PREFIX="${EPREFIX}"/usr
}

src_install() {
	emake INSTALL_ROOT="${D}" install
	einstalldocs
}
