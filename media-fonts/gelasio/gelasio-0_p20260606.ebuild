# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="7ab20e7e5c42791e603b9ee3201a0b49849cfdb2"

inherit font

DESCRIPTION="Serif typeface with the metrics of Georgia"
HOMEPAGE="https://github.com/SorkinType/Gelasio"
SRC_URI="https://github.com/SorkinType/Gelasio/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Gelasio-${COMMIT}"

LICENSE="OFL-1.1"
SLOT="0"
KEYWORDS="amd64"

src_compile() { :; }

FONT_S="${S}/fonts/ttf"
FONT_SUFFIX="ttf"
