# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Preload library that sends the connections of a program through proxies"
HOMEPAGE="https://github.com/rofl0r/proxychains-ng"
SRC_URI="https://github.com/rofl0r/proxychains-ng/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

src_configure() {
	tc-export CC
	./configure --prefix="${EPREFIX}/usr" --libdir="${EPREFIX}/usr/$(get_libdir)" \
		--sysconfdir="${EPREFIX}/etc" || die
}

src_install() {
	emake DESTDIR="${D}" install install-config
	# yoiCore: the name in most guides
	dosym proxychains4 /usr/bin/proxychains
	einstalldocs
}
