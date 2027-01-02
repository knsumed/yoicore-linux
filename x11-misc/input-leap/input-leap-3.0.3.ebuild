# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake xdg

DESCRIPTION="Share one mouse and keyboard between several computers"
HOMEPAGE="https://github.com/input-leap/input-leap"
SRC_URI="
	https://github.com/input-leap/input-leap/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	dev-libs/libei
	dev-libs/libportal:=
	dev-libs/openssl:=
	dev-qt/qtbase:6[gui,network,widgets]
	net-dns/avahi[mdnsresponder-compat]
	x11-libs/libICE
	x11-libs/libSM
	x11-libs/libX11
	x11-libs/libXext
	x11-libs/libXi
	x11-libs/libXinerama
	x11-libs/libXrandr
	x11-libs/libXtst
	x11-libs/libxkbcommon
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-cpp/gulrak-filesystem
	dev-qt/qttools:6[linguist]
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=(
		-DINPUTLEAP_BUILD_TESTS=OFF
		-DINPUTLEAP_BUILD_LIBEI=ON
		-DINPUTLEAP_BUILD_GULRAK_FILESYSTEM=OFF
	)
	cmake_src_configure
}
