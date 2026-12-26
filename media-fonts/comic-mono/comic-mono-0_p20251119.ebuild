# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="13eb162648d01d61ece424088dbf750ec80a1a62"

inherit font

DESCRIPTION="Legible monospace font in the style of Comic Sans"
HOMEPAGE="https://github.com/dtinth/comic-mono-font"
SRC_URI="https://github.com/dtinth/comic-mono-font/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/comic-mono-font-${COMMIT}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

FONT_SUFFIX="ttf"
