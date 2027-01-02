# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Perceptual JPEG encoder"
HOMEPAGE="https://github.com/google/guetzli"
SRC_URI="
	https://github.com/google/guetzli/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	media-libs/libpng:=
"
RDEPEND="${DEPEND}"

src_compile() {
	tc-export CC CXX AR PKG_CONFIG
	emake verbose=1
}

src_install() {
	dobin bin/Release/guetzli
	einstalldocs
}
