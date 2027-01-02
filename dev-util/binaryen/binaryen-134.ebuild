# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Compiler infrastructure and toolchain library for WebAssembly, in C++"
HOMEPAGE="https://github.com/WebAssembly/binaryen"
SRC_URI="
	https://github.com/WebAssembly/binaryen/archive/refs/tags/version_${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/binaryen-version_${PV}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=(
		-DBUILD_TESTS=OFF
	)
	cmake_src_configure
}
