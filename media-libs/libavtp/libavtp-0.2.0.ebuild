# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="Open source implementation of Audio Video Transport Protocol"
HOMEPAGE="https://github.com/Avnu/libavtp"
SRC_URI="
	https://github.com/Avnu/libavtp/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	dev-util/cmocka
	virtual/pkgconfig
"
