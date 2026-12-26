# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake flag-o-matic

DESCRIPTION="A library to access Binary Log File (BLF) files from Vector Informatik"
HOMEPAGE="https://github.com/Technica-Engineering/vector_blf"
SRC_URI="
	https://github.com/Technica-Engineering/vector_blf/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/vector_blf-${PV}"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	virtual/zlib:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_configure() {
	# upstream does not include it
	append-cxxflags -include cstdint
	local mycmakeargs=(
		-DOPTION_RUN_DOXYGEN=OFF
	)
	cmake_src_configure
}
