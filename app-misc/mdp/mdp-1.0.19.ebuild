# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit flag-o-matic toolchain-funcs

DESCRIPTION="Presentations in the terminal, written in Markdown"
HOMEPAGE="https://github.com/visit1985/mdp"
SRC_URI="
	https://github.com/visit1985/mdp/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	sys-libs/ncurses:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_compile() {
	append-cppflags "-I${ESYSROOT}/usr/include/ncursesw"
	# tinfo is a library of its own
	emake CC="$(tc-getCC)" LDFLAGS="${LDFLAGS}" LDLIBS="$($(tc-getPKG_CONFIG) --libs ncursesw)"
}

src_install() {
	emake DESTDIR="${D}" PREFIX="${EPREFIX}"/usr install
	einstalldocs
}
