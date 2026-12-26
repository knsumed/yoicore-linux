# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit font

DESCRIPTION="Space Grotesk, the proportional companion of Space Mono"
HOMEPAGE="https://github.com/floriankarsten/space-grotesk"
SRC_URI="https://github.com/floriankarsten/space-grotesk/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="OFL-1.1"
SLOT="0"
KEYWORDS="amd64"

FONT_S="${S}/fonts/otf"
FONT_SUFFIX="otf"
