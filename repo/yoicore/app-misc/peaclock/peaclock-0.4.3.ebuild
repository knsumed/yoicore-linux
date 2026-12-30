# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Colourful clock, timer and stopwatch for the terminal"
HOMEPAGE="https://github.com/octobanana/peaclock"
SRC_URI="https://github.com/octobanana/peaclock/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

DEPEND="dev-libs/icu:="
RDEPEND="${DEPEND}"

src_prepare() {
	# ICU and all the rest use libstdc++
	sed -i -e 's/ -stdlib=libc++//' CMakeLists.txt || die
	cmake_src_prepare
}

src_install() {
	cmake_src_install
	insinto /usr/share/${PN}
	doins -r cfg
}
