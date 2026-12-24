# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="C/C++ WebRTC network library featuring Data Channels, Media Transport, and WebSockets"
HOMEPAGE="https://github.com/paullouisageneau/libdatachannel"
SRC_URI="
	https://github.com/paullouisageneau/libdatachannel/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MPL-2.0"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-cpp/nlohmann_json
	dev-cpp/plog
	dev-libs/openssl:=
	net-libs/libjuice
	net-libs/libsrtp:=
	net-libs/usrsctp:=
"
RDEPEND="${DEPEND}"

src_configure() {
	local mycmakeargs=(
		-DPREFER_SYSTEM_LIB=ON
		-DNO_EXAMPLES=ON
		-DNO_TESTS=ON
	)
	cmake_src_configure
}
