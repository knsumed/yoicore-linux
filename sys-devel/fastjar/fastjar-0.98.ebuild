# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Sun java jar compatible archiver"
HOMEPAGE="https://savannah.nongnu.org/projects/fastjar"
SRC_URI="
	https://download.savannah.nongnu.org/releases/fastjar/fastjar-${PV}.tar.gz
"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	virtual/zlib:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
