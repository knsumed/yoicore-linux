# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

KFMIN=6.0
QTMIN=6.6

inherit ecm

DESCRIPTION="KWin effect that rounds the corners of windows"
HOMEPAGE="https://github.com/matinlotfali/KDE-Rounded-Corners"
SRC_URI="
	https://github.com/matinlotfali/KDE-Rounded-Corners/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/KDE-Rounded-Corners-${PV}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-qt/qtbase:6=[dbus,gui,widgets]
	kde-frameworks/kcmutils:6
	kde-frameworks/kconfig:6
	kde-frameworks/kconfigwidgets:6
	kde-frameworks/ki18n:6
	kde-plasma/kwin:6=
	media-libs/libepoxy
	x11-libs/libxcb:=
"
RDEPEND="${DEPEND}"
