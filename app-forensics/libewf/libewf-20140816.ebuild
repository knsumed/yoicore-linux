# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Library and tools for the Expert Witness (EnCase) disk image format"
HOMEPAGE="https://github.com/libyal/libewf-legacy"
SRC_URI="
	https://github.com/libyal/libewf-legacy/releases/download/${PV}/libewf-${PV}.tar.gz
"

LICENSE="LGPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-arch/bzip2:=
	dev-libs/openssl:=
	sys-apps/util-linux
	sys-libs/zlib:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_configure() {
	econf --disable-static --without-libfuse
}

src_install() {
	default
	find "${ED}" -name '*.la' -delete || die
}
