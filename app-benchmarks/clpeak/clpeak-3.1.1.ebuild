# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="A tool which profiles OpenCL devices to find their peak capacities (OpenCL/Vulkan support)"
HOMEPAGE="https://github.com/krrishnarraj/clpeak"
SRC_URI="
	https://github.com/krrishnarraj/clpeak/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="Unlicense"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	media-libs/shaderc
	media-libs/vulkan-loader
	virtual/opencl
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-cpp/clhpp
	dev-util/opencl-headers
	dev-util/vulkan-headers
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=(
		-DCLPEAK_ENABLE_CUDA=OFF
		-DCLPEAK_VERSION_OVERRIDE="${PV}"
	)
	cmake_src_configure
}
