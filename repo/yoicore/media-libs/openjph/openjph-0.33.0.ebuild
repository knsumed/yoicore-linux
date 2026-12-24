# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Open-source implementation of JPEG2000 Part-15"
HOMEPAGE="https://github.com/aous72/OpenJPH"
SRC_URI="
	https://github.com/aous72/OpenJPH/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/OpenJPH-${PV}"

LICENSE="BSD-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	media-libs/tiff:=
"
RDEPEND="${DEPEND}"
