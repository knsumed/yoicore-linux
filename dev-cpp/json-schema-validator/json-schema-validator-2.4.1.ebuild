# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="JSON schema validator for JSON for Modern C++"
HOMEPAGE="https://github.com/pboettch/json-schema-validator"
SRC_URI="
	https://github.com/pboettch/json-schema-validator/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-cpp/nlohmann_json
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-cpp/nlohmann_json
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=(
		-DBUILD_SHARED_LIBS=ON
		-DJSON_VALIDATOR_BUILD_TESTS=OFF
		-DJSON_VALIDATOR_BUILD_EXAMPLES=OFF
	)
	cmake_src_configure
}
