# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit font

DESCRIPTION="Monospaced companion of the Roboto font family"
HOMEPAGE="https://github.com/googlefonts/RobotoMono"
SRC_URI="https://github.com/googlefonts/RobotoMono/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/RobotoMono-${PV}"

LICENSE="OFL-1.1"
SLOT="0"
KEYWORDS="amd64"

FONT_S="${S}/fonts/ttf"
FONT_SUFFIX="ttf"
