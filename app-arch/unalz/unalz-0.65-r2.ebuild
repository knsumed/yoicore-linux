# Copyright 2020-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Extract ALZ archives"
HOMEPAGE="http://kippler.com/win/unalz/"

SRC_URI="mirror://debian/pool/main/u/${PN}/${PN}_${PV}.orig.tar.gz -> ${P}.tgz"
S="${WORKDIR}"/${PN}

LICENSE="ZLIB"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-arch/bzip2
	virtual/zlib:=
	virtual/libiconv
"
RDEPEND="${DEPEND}"

PATCHES=(
	"${FILESDIR}"/${P}-buildfix-wrong-data-type.patch
	"${FILESDIR}"/${P}-use-system-zlib.patch
	"${FILESDIR}"/${P}-use-system-bz2.patch
	"${FILESDIR}"/${P}-respect-compiler-flags.patch
	"${FILESDIR}"/${P}-remove-register.patch
)

src_compile() {
	emake linux-utf8
}

src_install() {
	dobin "${S}"/unalz
}
