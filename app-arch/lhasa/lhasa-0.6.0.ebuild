# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Free LZH/LHA archive tool (lha)"
HOMEPAGE="https://github.com/fragglet/lhasa"
SRC_URI="
	https://github.com/fragglet/lhasa/releases/download/v${PV}/lhasa-${PV}.tar.gz
"

LICENSE="ISC"
SLOT="0"
KEYWORDS="amd64"

src_configure() {
	econf --disable-static
}

src_install() {
	default
	find "${ED}" -name '*.la' -delete || die
}
