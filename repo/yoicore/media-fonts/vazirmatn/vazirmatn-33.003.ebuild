# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit font

DESCRIPTION="Persian and Arabic typeface"
HOMEPAGE="https://github.com/rastikerdar/vazirmatn"
SRC_URI="https://github.com/rastikerdar/vazirmatn/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="OFL-1.1"
SLOT="0"
KEYWORDS="amd64"

src_compile() { :; }

FONT_S="${S}/fonts/ttf"
FONT_SUFFIX="ttf"
