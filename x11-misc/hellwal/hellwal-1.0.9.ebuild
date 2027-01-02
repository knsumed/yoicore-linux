# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Fast generator of colour schemes from images"
HOMEPAGE="https://github.com/danihek/hellwal"
SRC_URI="https://github.com/danihek/hellwal/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

src_compile() {
	emake CC="$(tc-getCC)" CFLAGS="${CFLAGS}" LDFLAGS="${LDFLAGS} -lm"
}

src_install() {
	dobin hellwal
	dodoc -r templates themes
	einstalldocs
}
