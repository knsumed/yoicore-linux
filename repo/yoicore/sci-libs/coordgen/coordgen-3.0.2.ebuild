# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Schrodinger-developed 2D Coordinate Generation"
HOMEPAGE="https://github.com/schrodinger/coordgenlibs"
SRC_URI="
	https://github.com/schrodinger/coordgenlibs/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/coordgenlibs-${PV}"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/boost:=
	sci-libs/maeparser
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=(
		-DCOORDGEN_USE_MAEPARSER=ON
		-DCOORDGEN_BUILD_TESTS=OFF
		-DCOORDGEN_BUILD_EXAMPLE=OFF
	)
	cmake_src_configure
}
