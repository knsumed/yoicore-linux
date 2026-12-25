# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools

DESCRIPTION="Free utility to extract files from RAR archives"
HOMEPAGE="https://gitlab.com/bgermann/unrar-free"
SRC_URI="
	https://gitlab.com/bgermann/unrar-free/-/archive/${PV}/unrar-free-${PV}.tar.bz2 -> ${P}.tar.bz2
"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-arch/libarchive:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_prepare() {
	default
	eautoreconf
}
