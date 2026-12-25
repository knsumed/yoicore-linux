# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

KFMIN=6.0.0
QTMIN=6.6.0

inherit ecm

DESCRIPTION="Plasma widget that colours and restyles panels"
HOMEPAGE="https://github.com/luisbocanegra/plasma-panel-colorizer"
SRC_URI="https://github.com/luisbocanegra/plasma-panel-colorizer/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-qt/qtbase:6[dbus]
	dev-qt/qtdeclarative:6
	kde-plasma/layer-shell-qt:6
	kde-plasma/libplasma:6
"
RDEPEND="${DEPEND}
	dev-python/dbus-python
	kde-plasma/plasma-workspace:6
"

src_configure() {
	local mycmakeargs=(
		-DBUILD_PLUGIN=ON
		-DINSTALL_PLASMOID=ON
	)
	ecm_src_configure
}
