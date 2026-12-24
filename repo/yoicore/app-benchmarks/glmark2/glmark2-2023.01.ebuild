# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="OpenGL 2.0 and OpenGL ES 2.0 benchmark"
HOMEPAGE="https://github.com/glmark2/glmark2"
SRC_URI="https://github.com/glmark2/glmark2/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	media-libs/libjpeg-turbo:=
	media-libs/libpng:=
	media-libs/mesa[wayland]
	dev-libs/wayland
	x11-libs/libX11
"
DEPEND="
	${RDEPEND}
	dev-libs/wayland-protocols
"
BDEPEND="
	dev-util/wayland-scanner
	virtual/pkgconfig
"

src_configure() {
	local emesonargs=( -Dflavors=x11-gl,x11-glesv2,wayland-gl,wayland-glesv2 )
	meson_src_configure
}
