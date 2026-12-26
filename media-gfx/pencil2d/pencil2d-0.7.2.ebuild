# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit qmake-utils xdg

DESCRIPTION="Tool for hand-drawn animation"
HOMEPAGE="https://github.com/pencil2d/pencil"
SRC_URI="https://github.com/pencil2d/pencil/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/pencil-${PV}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-qt/qtbase:6[gui,network,widgets,xml]
	dev-qt/qtmultimedia:6
	dev-qt/qtsvg:6
"
DEPEND="
	${RDEPEND}
"
BDEPEND="
	dev-qt/qttools:6[linguist]
"

src_configure() {
	eqmake6 PREFIX="${EPREFIX}/usr" CONFIG-=debug_and_release CONFIG+=NO_TESTS
}

src_install() {
	emake INSTALL_ROOT="${D}" install
	einstalldocs
}
