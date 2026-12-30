# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Drag files from the terminal to a window, or drop them into it"
HOMEPAGE="https://github.com/mwh/dragon"
SRC_URI="https://github.com/mwh/dragon/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/dragon-${PV}"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="x11-libs/gtk+:3"
RDEPEND="${DEPEND}"
BDEPEND="virtual/pkgconfig"

src_compile() {
	# The name "dragon" belongs to the video player of KDE
	emake NAME=dragon-drop CC="$(tc-getCC) ${CFLAGS} ${LDFLAGS}"
}

src_install() {
	emake NAME=dragon-drop DESTDIR="${D}" PREFIX="${EPREFIX}"/usr install
	einstalldocs
}
