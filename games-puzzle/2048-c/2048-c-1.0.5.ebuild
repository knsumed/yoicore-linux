# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="The 2048 game for the terminal in C"
HOMEPAGE="https://github.com/mevdschee/2048.c"
SRC_URI="https://github.com/mevdschee/2048.c/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/2048.c-${PV}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

src_compile() {
	emake CC="$(tc-getCC)" 2048
}

src_install() {
	dobin 2048
	einstalldocs
}
