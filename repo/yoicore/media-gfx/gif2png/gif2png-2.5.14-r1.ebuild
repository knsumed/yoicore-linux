# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=7

inherit toolchain-funcs

DESCRIPTION="Converts images from gif format to png format"
HOMEPAGE="http://catb.org/~esr/gif2png/"
SRC_URI="http://catb.org/~esr/${PN}/${P}.tar.gz"

LICENSE="ZLIB"
SLOT="0"
KEYWORDS="amd64"

RDEPEND=">=media-libs/libpng-1.2:0=
	virtual/zlib:="
DEPEND="${RDEPEND}"

# Tests are known to fail, #688702
# EOL; Upstream has rewritten gif2png in Go
RESTRICT=test

src_prepare() {
	default

	tc-export CC

	# web2png is Python 2 code
	sed -e '/^all:\|^install:\|^\tcp gif2png/s: web2png\(\.1\)\?::' -i Makefile || die
}

src_install() {
	emake DESTDIR="${D}" prefix="${EPREFIX}/usr" install
}
