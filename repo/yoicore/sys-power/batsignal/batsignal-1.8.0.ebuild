# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="A lightweight battery monitor daemon"
HOMEPAGE="https://github.com/electrickite/batsignal"
SRC_URI="
	https://github.com/electrickite/batsignal/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="ISC"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	x11-libs/libnotify
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_compile() {
	emake CC="$(tc-getCC)" CFLAGS_EXTRA= LDFLAGS_EXTRA= PREFIX="${EPREFIX}"/usr
}

src_install() {
	emake CC="$(tc-getCC)" CFLAGS_EXTRA= LDFLAGS_EXTRA= PREFIX="${EPREFIX}"/usr \
		MANPREFIX="${EPREFIX}"/usr/share/man DESTDIR="${D}" install
	einstalldocs
}
