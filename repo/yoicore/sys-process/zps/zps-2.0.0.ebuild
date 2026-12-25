# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="A small utility for listing and cleaning up zombie processes"
HOMEPAGE="https://github.com/orhun/zps"
SRC_URI="
	https://github.com/orhun/zps/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	virtual/pkgconfig
"
