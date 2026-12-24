# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..14} )

inherit meson python-any-r1 xdg

DESCRIPTION="Falling sand game that simulates physics, chemistry and electronics"
HOMEPAGE="https://powdertoy.co.uk"
SRC_URI="
	https://github.com/The-Powder-Toy/The-Powder-Toy/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/The-Powder-Toy-${PV}"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-arch/bzip2:=
	dev-lang/luajit:=
	dev-libs/jsoncpp:=
	media-libs/libpng:=
	media-libs/libsdl2
	net-misc/curl
	sci-libs/fftw:3.0=
"
RDEPEND="${DEPEND}"
BDEPEND="
	${PYTHON_DEPS}
	virtual/pkgconfig
"

src_configure() {
	local emesonargs=(
		-Dcan_install=no
		-Dignore_updates=true
		-Dlua=luajit
		-Dstatic=none
		-Dworkaround_noncpp_lua=true
		-Dx86_sse=sse2
	)
	meson_src_configure
}
