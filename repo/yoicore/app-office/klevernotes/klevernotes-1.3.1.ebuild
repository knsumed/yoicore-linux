# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit ecm

DESCRIPTION="Note-taking and management application using markdown"
HOMEPAGE="https://apps.kde.org/klevernotes"
SRC_URI="
	https://invent.kde.org/office/klevernotes/-/archive/v${PV}/klevernotes-v${PV}.tar.bz2 -> ${P}.tar.bz2
"
S="${WORKDIR}/klevernotes-v${PV}"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/kirigami-addons:6
	dev-qt/qtbase:6[gui,widgets]
	dev-qt/qtdeclarative:6
	dev-qt/qtwebchannel:6
	dev-qt/qtwebengine:6[widgets]
	kde-frameworks/kcolorscheme:6
	kde-frameworks/kconfig:6
	kde-frameworks/kcoreaddons:6
	kde-frameworks/ki18n:6
	kde-frameworks/kiconthemes:6
	kde-frameworks/kio:6
	kde-frameworks/kirigami:6
	kde-frameworks/kitemmodels:6
	kde-frameworks/qqc2-desktop-style:6
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
