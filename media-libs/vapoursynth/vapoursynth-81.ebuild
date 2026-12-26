# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_EXT=1
DISTUTILS_USE_PEP517=meson-python
PYTHON_COMPAT=( python3_{12..14} )

inherit distutils-r1

DESCRIPTION="Video processing framework, scripted in Python"
HOMEPAGE="http://www.vapoursynth.com"
SRC_URI="
	https://github.com/vapoursynth/vapoursynth/archive/refs/tags/R${PV}.tar.gz -> ${P}.gh.tar.gz
	https://github.com/KhronosGroup/glslang/archive/refs/tags/vulkan-sdk-1.4.357.0.tar.gz -> glslang-vulkan-sdk-1.4.357.0.tar.gz
"
S="${WORKDIR}/vapoursynth-R${PV}"

LICENSE="LGPL-2.1+ OFL-1.1 Apache-2.0 BSD BSD-2 GPL-3+ MIT"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	media-libs/zimg:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-python/cython[${PYTHON_USEDEP}]
	dev-util/vulkan-headers
	virtual/pkgconfig
"

python_prepare_all() {
	# always built in statically: upstream offers no switch for the glslang of the system
	mv "${WORKDIR}"/glslang-vulkan-sdk-1.4.357.0 subprojects/glslang || die
	cp -r subprojects/packagefiles/glslang/. subprojects/glslang/ || die
	distutils-r1_python_prepare_all
}
