# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="Quake 1 port with Vulkan rendering"
HOMEPAGE="https://github.com/Novum/vkquake"
SRC_URI="
	https://github.com/Novum/vkQuake/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/vkQuake-${PV}"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	media-libs/flac:=
	media-libs/libsdl3
	media-libs/libvorbis
	media-libs/opusfile
	media-libs/vulkan-loader
	media-sound/mpg123
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-util/glslang
	dev-util/spirv-tools
	dev-util/vulkan-headers
	virtual/pkgconfig
"

src_configure() {
	local emesonargs=(
		-Ddo_userdirs=enabled
	)
	meson_src_configure
}

src_install() {
	dobin "${BUILD_DIR}"/vkquake
	einstalldocs
}

pkg_postinst() {
	elog "Put the id1 directory of Quake in ~/.vkquake"
}
