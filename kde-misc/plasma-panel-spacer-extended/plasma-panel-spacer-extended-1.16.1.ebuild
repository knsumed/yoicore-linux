# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

KFMIN=6.0.0
QTMIN=6.6.0

inherit ecm

DESCRIPTION="Panel spacer for Plasma with mouse gestures"
HOMEPAGE="https://github.com/luisbocanegra/plasma-panel-spacer-extended"
SRC_URI="https://github.com/luisbocanegra/plasma-panel-spacer-extended/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-qt/qtbase:6
	dev-qt/qtdeclarative:6
	kde-frameworks/kconfig:6
	kde-frameworks/kcoreaddons:6
	kde-frameworks/kio:6
	kde-frameworks/kjobwidgets:6
	kde-frameworks/kservice:6
	kde-plasma/libplasma:6
"
RDEPEND="${DEPEND}
	kde-plasma/plasma-workspace:6
"
