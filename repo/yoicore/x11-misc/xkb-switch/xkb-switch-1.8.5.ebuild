# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Query and change the XKB layout"
HOMEPAGE="https://github.com/grwlf/xkb-switch"
SRC_URI="
	https://github.com/grwlf/xkb-switch/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	x11-libs/libX11
	x11-libs/libxkbfile
"
RDEPEND="${DEPEND}"
BDEPEND="
	x11-base/xorg-proto
"
