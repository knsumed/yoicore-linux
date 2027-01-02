# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Realtime safe OSC Messaging"
HOMEPAGE="https://github.com/fundamental/rtosc"
SRC_URI="
	https://github.com/fundamental/rtosc/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	dev-ruby/asciidoctor
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=(
		-DCMAKE_POLICY_VERSION_MINIMUM=3.5
		-DRTOSC_BUILD_SHARED_LIBS=ON
	)
	cmake_src_configure
}
