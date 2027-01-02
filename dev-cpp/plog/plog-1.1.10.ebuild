# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Portable, simple and extensible C++ logging library (headers only)"
HOMEPAGE="https://github.com/SergiusTheBest/plog"
SRC_URI="
	https://github.com/SergiusTheBest/plog/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

src_configure() {
	local mycmakeargs=(
		-DPLOG_BUILD_SAMPLES=OFF
	)
	cmake_src_configure
}
