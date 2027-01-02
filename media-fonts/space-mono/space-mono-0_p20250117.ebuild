# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="329858c2c4dbd3476f972a4ae00624b018cf4b81"

inherit font

DESCRIPTION="Space Mono, a fixed-width display typeface"
HOMEPAGE="https://github.com/googlefonts/spacemono"
SRC_URI="https://github.com/googlefonts/spacemono/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/spacemono-${COMMIT}"

LICENSE="OFL-1.1"
SLOT="0"
KEYWORDS="amd64"

FONT_S="${S}/fonts/ttf"
FONT_SUFFIX="ttf"
