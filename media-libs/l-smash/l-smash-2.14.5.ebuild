# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="MP4 muxer, demuxer and tools"
HOMEPAGE="https://github.com/l-smash/l-smash"
SRC_URI="
	https://github.com/l-smash/l-smash/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="ISC"
SLOT="0"
KEYWORDS="amd64"

src_configure() {
	# not autoconf
	./configure --prefix="${EPREFIX}"/usr --libdir="${EPREFIX}/usr/$(get_libdir)" \
		--cc="$(tc-getCC)" --enable-shared --extra-cflags="${CFLAGS}" \
		--extra-ldflags="${LDFLAGS}" || die
}

src_compile() {
	emake AR="$(tc-getAR)" RANLIB="$(tc-getRANLIB)" STRIP=:
}
