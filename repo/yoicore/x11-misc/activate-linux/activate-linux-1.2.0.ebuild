# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Activation watermark on the screen, for Linux"
HOMEPAGE="https://github.com/MrGlockenspiel/activate-linux"
SRC_URI="https://github.com/MrGlockenspiel/activate-linux/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/libconfig:=
	dev-libs/wayland
	x11-libs/cairo[X]
	x11-libs/libX11
	x11-libs/libXext
	x11-libs/libXfixes
	x11-libs/libXinerama
	x11-libs/libXrandr
	x11-libs/pango
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-libs/wayland-protocols
	dev-util/wayland-scanner
	virtual/pkgconfig
"

src_compile() {
	# from the environment: the Makefile adds the backend flags to them
	CFLAGS="${CFLAGS} -std=gnu17" emake CC="$(tc-getCC)" activate-linux
}

src_install() {
	dobin activate-linux
	doman activate-linux.1
	einstalldocs
}
