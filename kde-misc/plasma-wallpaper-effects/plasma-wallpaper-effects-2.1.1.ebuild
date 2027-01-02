# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

KFMIN=6.0.0
QTMIN=6.6.0

inherit ecm

DESCRIPTION="Plasma widget that adds effects to wallpapers"
HOMEPAGE="https://github.com/luisbocanegra/plasma-wallpaper-effects"
SRC_URI="https://github.com/luisbocanegra/plasma-wallpaper-effects/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	kde-plasma/libplasma:6
	kde-plasma/plasma5support:6
"
RDEPEND="${DEPEND}
	kde-plasma/plasma-workspace:6
"
