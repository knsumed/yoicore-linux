# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit font

DESCRIPTION="Contemporary sans-serif typeface"
HOMEPAGE="https://github.com/kaspernordkvist/uncut_sans"
SRC_URI="https://github.com/kaspernordkvist/uncut_sans/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/uncut_sans-${PV}"

LICENSE="OFL-1.1"
SLOT="0"
KEYWORDS="amd64"

FONT_S="${S}/Static"
FONT_SUFFIX="otf"
