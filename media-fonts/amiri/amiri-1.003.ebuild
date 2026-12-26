# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit font

DESCRIPTION="Classical Arabic typeface in Naskh style"
HOMEPAGE="https://github.com/aliftype/amiri"
SRC_URI="https://github.com/aliftype/amiri/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="OFL-1.1"
SLOT="0"
KEYWORDS="amd64"

src_compile() { :; }

FONT_S="${S}/fonts"
FONT_SUFFIX="ttf"
