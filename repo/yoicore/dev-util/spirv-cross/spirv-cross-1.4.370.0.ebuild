# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Tool and library for parsing and converting SPIR-V to other shader languages"
HOMEPAGE="https://github.com/KhronosGroup/SPIRV-Cross"
SRC_URI="
	https://github.com/KhronosGroup/SPIRV-Cross/archive/refs/tags/vulkan-sdk-${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/SPIRV-Cross-vulkan-sdk-${PV}"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="amd64"

src_configure() {
	local mycmakeargs=(
		-DSPIRV_CROSS_SHARED=ON
		-DSPIRV_CROSS_ENABLE_TESTS=OFF
	)
	cmake_src_configure
}
