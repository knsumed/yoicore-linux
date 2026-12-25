# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Fast converter of JSON to lines that grep can read"
HOMEPAGE="https://github.com/adamritter/fastgron"
SRC_URI="https://github.com/adamritter/fastgron/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	net-misc/curl
"
RDEPEND="${DEPEND}"
