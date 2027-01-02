# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Library that simplifies the drawing of beautiful curves"
HOMEPAGE="https://github.com/fontforge/libspiro"
SRC_URI="
	https://github.com/fontforge/libspiro/releases/download/${PV}/libspiro-dist-${PV}.tar.gz
"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

src_configure() {
	econf --disable-static
}

src_install() {
	default
	find "${ED}" -name '*.la' -delete || die
}
