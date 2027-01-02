# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Utility for conversion between various byte representations and the ASCII character table"
HOMEPAGE="http://www.catb.org/~esr/ascii"
SRC_URI="
	http://www.catb.org/~esr/ascii/ascii-${PV}.tar.gz
"

LICENSE="BSD-2"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	dev-ruby/asciidoctor
"

src_prepare() {
	default
	sed -i -e "s/ -Werror//" Makefile || die
}

src_compile() {
	tc-export CC CXX PKG_CONFIG
	emake CC="${CC}" ascii ascii.1
}

src_install() {
	dobin ascii
	doman ascii.1
	einstalldocs
}
