# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="A library written in C that connects with several Nintendo Wii remotes"
HOMEPAGE="https://github.com/wiiuse/wiiuse"
SRC_URI="
	https://github.com/wiiuse/wiiuse/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	net-wireless/bluez
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=(
		-DBUILD_SHARED_LIBS=ON
		-DBUILD_EXAMPLE_SDL=NO
	)
	cmake_src_configure
}
