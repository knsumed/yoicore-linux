# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="A json parser for the shell"
HOMEPAGE="https://github.com/keenerd/jshon"
SRC_URI="
	https://github.com/keenerd/jshon/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/jansson
"
RDEPEND="${DEPEND}"

src_prepare() {
	default
	sed -i -e "s/ -Werror//" Makefile || die
}

src_compile() {
	tc-export CC CXX PKG_CONFIG
	emake CC="${CC}" CXX="${CXX}"
}

src_install() {
	emake DESTDIR="${D}" PREFIX="${EPREFIX}/usr" install
	einstalldocs
}
