# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="A very small data compression library"
HOMEPAGE="http://software.schmorp.de/pkg/liblzf.html"
SRC_URI="
	http://dist.schmorp.de/liblzf/liblzf-${PV}.tar.gz
"

LICENSE="BSD-2"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	virtual/pkgconfig
"

src_install() {
	# no DESTDIR
	emake prefix="${ED}/usr" exec_prefix="${ED}/usr" bindir="${ED}/usr/bin" \
		libdir="${ED}/usr/lib" includedir="${ED}/usr/include" install
	einstalldocs
}
