# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

KFMIN=6.0.0
QTMIN=6.6.0

inherit ecm

DESCRIPTION="Video wallpaper for Plasma with blur and pause effects"
HOMEPAGE="https://github.com/luisbocanegra/plasma-smart-video-wallpaper-reborn"
SRC_URI="https://github.com/luisbocanegra/plasma-smart-video-wallpaper-reborn/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/plasma-smart-video-wallpaper-reborn-${PV}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-qt/qtbase:6
	dev-qt/qtdeclarative:6
	kde-frameworks/kcoreaddons:6
	kde-frameworks/ki18n:6
	kde-plasma/knighttime:6
	kde-plasma/libplasma:6
"
RDEPEND="${DEPEND}
	dev-qt/qtmultimedia:6
	kde-plasma/plasma-workspace:6
"
