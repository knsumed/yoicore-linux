# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Configurable fortune cookie proclaiming cow (and a few other creatures)"
HOMEPAGE="https://github.com/anthraxx/cowfortune"
SRC_URI="
	https://github.com/anthraxx/cowfortune/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	games-misc/cowsay
	games-misc/fortune-mod
"
RDEPEND="${DEPEND}"

src_compile() {
	tc-export CC CXX PKG_CONFIG
	emake CC="${CC}" CXX="${CXX}"
}

src_install() {
	emake DESTDIR="${D}" PREFIX="${EPREFIX}/usr" install
	einstalldocs
}
