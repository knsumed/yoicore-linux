# Copyright 1999-2023 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit font

DESCRIPTION="Lato font"
HOMEPAGE="https://www.latofonts.com/"
# upstream's file server turns the build machines away: FreeBSD's copy of the same file first
SRC_URI="
	http://distcache.FreeBSD.org/ports-distfiles/lato/Lato2OFL.zip -> ${P}.zip
	https://www.latofonts.com/files/Lato2OFL.zip -> ${P}.zip
"

S="${WORKDIR}/Lato2OFL"

LICENSE="OFL-1.1"
SLOT="0"
KEYWORDS="amd64"

DOCS="OFL.txt README.txt"
FONT_SUFFIX="ttf"

BDEPEND="app-arch/unzip"
