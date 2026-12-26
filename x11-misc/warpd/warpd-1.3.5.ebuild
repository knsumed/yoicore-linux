# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Control the pointer with the keyboard"
HOMEPAGE="https://github.com/rvaiya/warpd"
SRC_URI="https://github.com/rvaiya/warpd/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/wayland
	x11-libs/cairo
	x11-libs/libX11
	x11-libs/libXcursor
	x11-libs/libXext
	x11-libs/libXfixes
	x11-libs/libXft
	x11-libs/libXi
	x11-libs/libXinerama
	x11-libs/libXtst
	x11-libs/libxkbcommon
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_compile() {
	emake CC="$(tc-getCC)" PREFIX="${EPREFIX}/usr" DISABLE_WAYLAND=
}

src_install() {
	dobin bin/warpd
	gunzip -k files/warpd.1.gz || die
	doman files/warpd.1
	einstalldocs
}
