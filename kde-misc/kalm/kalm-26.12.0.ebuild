# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit ecm

DESCRIPTION="Kalm can teach you different breathing techniques"
HOMEPAGE="https://apps.kde.org/kalm"
SRC_URI="
	https://download.kde.org/stable/release-service/${PV}/src/kalm-${PV}.tar.xz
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
