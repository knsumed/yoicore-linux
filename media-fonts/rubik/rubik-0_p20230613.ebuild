# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="e337a5f69a9bea30e58d05bd40184d79cc099628"

inherit font

DESCRIPTION="Sans-serif typeface with slightly rounded corners"
HOMEPAGE="https://github.com/googlefonts/rubik"
SRC_URI="https://github.com/googlefonts/rubik/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/rubik-${COMMIT}"

LICENSE="OFL-1.1"
SLOT="0"
KEYWORDS="amd64"

FONT_S="${S}/fonts/variable"
FONT_SUFFIX="ttf"
