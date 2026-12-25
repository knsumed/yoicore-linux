# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Menu utility for X that reads its entries from standard input"
HOMEPAGE="https://github.com/phillbush/xmenu"
SRC_URI="https://github.com/phillbush/xmenu/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	media-libs/fontconfig
	media-libs/imlib2[X]
	x11-libs/libX11
	x11-libs/libXft
	x11-libs/libXinerama
"
RDEPEND="${DEPEND}"

src_compile() {
	emake CC="$(tc-getCC)" LOCALINC="${ESYSROOT}/usr/include" X11INC="${ESYSROOT}/usr/include" LOCALLIB="${ESYSROOT}/usr/lib" X11LIB="${ESYSROOT}/usr/lib"
}

src_install() {
	dobin xmenu
	doman xmenu.1
	einstalldocs
}
