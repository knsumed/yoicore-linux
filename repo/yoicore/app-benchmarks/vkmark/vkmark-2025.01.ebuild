# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="Vulkan benchmark"
HOMEPAGE="https://github.com/vkmark/vkmark"
SRC_URI="https://github.com/vkmark/vkmark/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="LGPL-2.1+"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	media-libs/assimp:=
	media-libs/mesa[wayland]
	media-libs/vulkan-loader
	dev-libs/wayland
	x11-libs/libdrm
	x11-libs/libxcb:=
	x11-libs/xcb-util-wm
"
DEPEND="
	${RDEPEND}
	dev-libs/wayland-protocols
	dev-util/vulkan-headers
	media-libs/glm
"
BDEPEND="
	dev-util/wayland-scanner
	virtual/pkgconfig
"
