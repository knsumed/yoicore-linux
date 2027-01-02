# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit ecm

DESCRIPTION="Convergent TV guide based on Kirigami"
HOMEPAGE="https://apps.kde.org/telly-skout"
SRC_URI="
	https://download.kde.org/stable/release-service/${PV}/src/telly-skout-${PV}.tar.xz
"

LICENSE="GPL-2+ LGPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/kirigami-addons:6
	dev-qt/qtbase:6[gui,widgets]
	dev-qt/qtdeclarative:6
	kde-frameworks/kconfig:6
	kde-frameworks/kcoreaddons:6
	kde-frameworks/kcrash:6
	kde-frameworks/ki18n:6
	kde-frameworks/kirigami:6
	kde-frameworks/qqc2-desktop-style:6
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
