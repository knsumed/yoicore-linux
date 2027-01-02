# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit ecm

DESCRIPTION="A tactical game for one or two players, where players place and convert tiles with the goal of controlling the majority of the board"
HOMEPAGE="https://apps.kde.org/kdominate"
SRC_URI="
	https://download.kde.org/stable/release-service/${PV}/src/kdominate-${PV}.tar.xz
"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-qt/qtbase:6[gui,widgets]
	dev-qt/qtsvg:6
	kde-apps/libkdegames
	kde-frameworks/kconfig:6
	kde-frameworks/kconfigwidgets:6
	kde-frameworks/kcoreaddons:6
	kde-frameworks/kcrash:6
	kde-frameworks/kdbusaddons:6
	kde-frameworks/ki18n:6
	kde-frameworks/kiconthemes:6
	kde-frameworks/kwidgetsaddons:6
	kde-frameworks/kxmlgui:6
"
RDEPEND="${DEPEND}"
BDEPEND="
	kde-frameworks/kdoctools:6
	virtual/pkgconfig
"
