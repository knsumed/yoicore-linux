# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="A C++ binding for the OpenGL API, generated using the gl.xml specification"
HOMEPAGE="http://www.glbinding.org"
SRC_URI="
	https://github.com/cginternals/glbinding/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	media-libs/glfw
	media-libs/libglvnd
	media-libs/mesa
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=(
		-DOPTION_BUILD_TESTS=OFF
		-DOPTION_BUILD_EXAMPLES=OFF
		-DOPTION_BUILD_TOOLS=OFF
	)
	cmake_src_configure
}
