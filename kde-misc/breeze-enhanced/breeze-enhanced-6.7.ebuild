# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

KFMIN=6.0.0
QTMIN=6.6.0

inherit ecm

DESCRIPTION="Fork of the Breeze window decoration with more options"
HOMEPAGE="https://github.com/tsujan/BreezeEnhanced"
SRC_URI="https://github.com/tsujan/BreezeEnhanced/archive/refs/tags/V${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/BreezeEnhanced-${PV}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-qt/qtbase:6[dbus]
	kde-frameworks/kcmutils:6
	kde-frameworks/kconfig:6
	kde-frameworks/kcoreaddons:6
	kde-frameworks/kguiaddons:6
	kde-frameworks/ki18n:6
	kde-frameworks/kwindowsystem:6
	kde-plasma/kdecoration:6
"
RDEPEND="${DEPEND}"
