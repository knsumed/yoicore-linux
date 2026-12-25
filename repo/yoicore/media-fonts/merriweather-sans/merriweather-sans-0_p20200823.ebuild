# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="bb6bd99bf9eb756723f2428629659a638702d335"

inherit font

DESCRIPTION="Sans-serif typeface that is pleasant to read on screens"
HOMEPAGE="https://github.com/SorkinType/Merriweather-Sans"
SRC_URI="https://github.com/SorkinType/Merriweather-Sans/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Merriweather-Sans-${COMMIT}"

LICENSE="OFL-1.1"
SLOT="0"
KEYWORDS="amd64"

FONT_S="${S}/fonts/ttf"
FONT_SUFFIX="ttf"
