# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="View and edit the comments of Ogg Opus files"
HOMEPAGE="https://github.com/fmang/opustags"
SRC_URI="
	https://github.com/fmang/opustags/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	media-libs/libogg
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
