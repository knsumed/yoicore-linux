# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# advina's default font ("Outfit", found through fontconfig).
OUTFIT_COMMIT="902773808eb372f70fb34e8946dd1ffe604efc79"

inherit font

DESCRIPTION="Outfit, a geometric sans-serif typeface"
HOMEPAGE="https://github.com/Outfitio/Outfit-Fonts"
SRC_URI="https://github.com/Outfitio/Outfit-Fonts/archive/${OUTFIT_COMMIT}.tar.gz -> ${P}.tar.gz"
S="${WORKDIR}/Outfit-Fonts-${OUTFIT_COMMIT}"

LICENSE="OFL-1.1"
SLOT="0"
KEYWORDS="amd64"

FONT_S="${S}/fonts/ttf"
FONT_SUFFIX="ttf"
DOCS=( AUTHORS.txt README.md )
