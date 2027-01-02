# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit flag-o-matic

DESCRIPTION="High-speed network authentication cracking tool"
HOMEPAGE="https://nmap.org/ncrack"
SRC_URI="
	https://github.com/nmap/ncrack/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/openssl:=
	virtual/zlib:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_configure() {
	# umac.c is compiled twice with the same global
	append-cflags -fcommon
	# the bundled OpenSSH misreads zlib 1.3 and later
	econf --without-zlib-version-check
}
