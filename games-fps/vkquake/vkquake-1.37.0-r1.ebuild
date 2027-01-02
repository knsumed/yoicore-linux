# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop meson xdg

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
	domenu Misc/vkquake.desktop
	newicon -s 256 Misc/vkQuake_256.png vkquake.png
	einstalldocs
}

pkg_postinst() {
	xdg_pkg_postinst
	elog "Put the id1 directory of Quake in ~/.vkquake"
}
