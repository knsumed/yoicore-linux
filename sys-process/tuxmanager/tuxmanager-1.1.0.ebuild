# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop qmake-utils xdg

DESCRIPTION="A Linux Task Manager alternative built with Qt6"
HOMEPAGE="https://github.com/benapetr/TuxManager"
SRC_URI="
	https://github.com/benapetr/TuxManager/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/TuxManager-${PV}"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-qt/qtbase:6[gui,widgets]
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-qt/qttools:6[linguist]
	virtual/pkgconfig
"

src_configure() {
	eqmake6 src/TuxManager.pro
}

src_install() {
	# upstream installs into /opt
	dobin tux-manager
	domenu packaging/data/io.github.benapetr.TuxManager.desktop
	doicon -s scalable src/tux_manager_icon.svg
	insinto /usr/share/metainfo
	doins packaging/data/io.github.benapetr.TuxManager.metainfo.xml
	einstalldocs
}
