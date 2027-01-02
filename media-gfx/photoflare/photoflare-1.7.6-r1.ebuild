# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit qmake-utils xdg

DESCRIPTION="Quick, simple but powerful Qt-based image editor inspired by PhotoFiltre"
HOMEPAGE="https://photoflare.io"
SRC_URI="
	https://github.com/PhotoFlare/photoflare/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-qt/qtbase:6[gui,network,widgets]
	media-gfx/graphicsmagick:=[cxx]
"
RDEPEND="
	${DEPEND}
	dev-qt/qtimageformats:6
"
BDEPEND="
	dev-qt/qttools:6[linguist]
"

# Linked by the program.
RDEPEND+=" llvm-runtimes/openmp"
DEPEND+=" llvm-runtimes/openmp"

src_configure() {
	eqmake6 Photoflare.pro PREFIX="${EPREFIX}"/usr
}

src_install() {
	emake INSTALL_ROOT="${D}" install
	einstalldocs
}
