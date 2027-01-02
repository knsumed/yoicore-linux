# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit font

DESCRIPTION="Geometric sans-serif typeface for Latin and Devanagari"
HOMEPAGE="https://github.com/itfoundry/poppins"
SRC_URI="https://github.com/itfoundry/poppins/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Poppins-${PV}"

LICENSE="OFL-1.1"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	app-arch/unzip
"

FONT_S="${WORKDIR}/ttf"
FONT_SUFFIX="ttf"

src_prepare() {
	default
	unzip -qj products/Poppins-${PV}-GoogleFonts-TTF.zip "*.ttf" -d "${WORKDIR}"/ttf || die
}
