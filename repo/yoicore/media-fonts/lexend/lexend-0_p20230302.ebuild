# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="7894f02b2e7eabc48595f1d4eff3b17b48c6e651"

inherit font

DESCRIPTION="Variable typeface designed to help reading"
HOMEPAGE="https://github.com/googlefonts/lexend"
SRC_URI="https://github.com/googlefonts/lexend/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/lexend-${COMMIT}"

LICENSE="OFL-1.1"
SLOT="0"
KEYWORDS="amd64"

FONT_S="${S}/fonts/lexend/ttf"
FONT_SUFFIX="ttf"
