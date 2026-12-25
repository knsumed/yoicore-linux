# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit ecm

DESCRIPTION="Git gui client"
HOMEPAGE="https://apps.kde.org/kommit"
SRC_URI="
	https://invent.kde.org/sdk/kommit/-/archive/v${PV}/kommit-v${PV}.tar.bz2 -> ${P}.tar.bz2
"
S="${WORKDIR}/kommit-v${PV}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/libgit2
	dev-libs/openssl:=
	dev-qt/qtbase:6[gui,widgets]
	dev-qt/qtcharts:6
	kde-apps/dolphin:6
	kde-frameworks/kconfig:6
	kde-frameworks/kconfigwidgets:6
	kde-frameworks/kcoreaddons:6
	kde-frameworks/kcrash:6
	kde-frameworks/kdbusaddons:6
	kde-frameworks/ki18n:6
	kde-frameworks/kiconthemes:6
	kde-frameworks/kio:6
	kde-frameworks/kparts:6
	kde-frameworks/ktexteditor:6
	kde-frameworks/kwidgetsaddons:6
	kde-frameworks/kxmlgui:6
	kde-frameworks/syntax-highlighting:6
"
RDEPEND="${DEPEND}"
BDEPEND="
	kde-frameworks/kdoctools:6
	virtual/pkgconfig
"
