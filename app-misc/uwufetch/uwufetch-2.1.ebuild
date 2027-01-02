# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="A meme system info tool for Linux, based on nyan/uwu trend on r/linuxmasterrace"
HOMEPAGE="https://github.com/TheDarkBug/uwufetch"
SRC_URI="
	https://github.com/TheDarkBug/uwufetch/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

src_prepare() {
	default
	# no git in the tarball; the program is linked with the static libfetch
	sed -i -e "s/^UWUFETCH_VERSION = .*/UWUFETCH_VERSION = ${PV}/" \
		-e "s/^CFLAGS = -O3/CFLAGS += ${CPPFLAGS}/" \
		-e '/cp lib$(LIB_FILES/d' -e '/cp $(LIB_FILES/d' Makefile || die
}

src_compile() {
	emake CC="$(tc-getCC) ${LDFLAGS}" AR="$(tc-getAR)" build
}

src_install() {
	emake CC="$(tc-getCC) ${LDFLAGS}" AR="$(tc-getAR)" DESTDIR="${ED}/usr" ETC_DIR="${ED}/etc" install
	einstalldocs
}
