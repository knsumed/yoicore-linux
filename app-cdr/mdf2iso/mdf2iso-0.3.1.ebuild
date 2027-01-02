# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Converts Alcohol 120% .mdf files to .iso files"
HOMEPAGE="https://salsa.debian.org/debian/mdf2iso"
SRC_URI="
	https://deb.debian.org/debian/pool/main/m/mdf2iso/mdf2iso_${PV}.orig.tar.gz
"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	virtual/pkgconfig
"
