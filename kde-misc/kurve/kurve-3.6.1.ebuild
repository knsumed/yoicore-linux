# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

KFMIN=6.0.0
QTMIN=6.6.0

inherit ecm

DESCRIPTION="Audio visualizer widget for Plasma based on cava"
HOMEPAGE="https://github.com/luisbocanegra/kurve"
SRC_URI="https://github.com/luisbocanegra/kurve/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/plasma-audio-visualizer-${PV}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-qt/qtbase:6
	dev-qt/qtdeclarative:6
	kde-plasma/libplasma:6
"
RDEPEND="${DEPEND}
	kde-plasma/plasma-workspace:6
	media-sound/cava
"

src_configure() {
	local mycmakeargs=(
		-DBUILD_PLUGIN=ON
		-DINSTALL_PLASMOID=ON
	)
	ecm_src_configure
}
