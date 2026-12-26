# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Hebrew spell-checker"
HOMEPAGE="http://www.ivrix.org.il"
SRC_URI="
	http://hspell.ivrix.org.il/hspell-${PV}.tar.gz
"

LICENSE="AGPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-lang/perl
	virtual/zlib:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-lang/perl
	sys-apps/gawk
	virtual/pkgconfig
"

src_configure() {
	econf --enable-linginfo --enable-fatverb --enable-shared
}

src_compile() {
	# -j1: no rule for the generated dmask.c in linginfo.lo
	# the generator scripts load PrefixBits.pl from the current directory
	PERL_USE_UNSAFE_INC=1 emake -j1
}
