# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools

DESCRIPTION="Check and repair tools for NTFS file systems"
HOMEPAGE="https://github.com/ntfsprogs-plus/ntfsprogs-plus"
SRC_URI="
	https://github.com/ntfsprogs-plus/ntfsprogs-plus/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="GPL-2+ LGPL-2+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/libgcrypt:=
	sys-apps/util-linux
"
RDEPEND="
	${DEPEND}
	!sys-fs/ntfs3g[ntfsprogs(+)]
"
BDEPEND="
	virtual/pkgconfig
"

src_prepare() {
	default
	eautoreconf
}

src_configure() {
	# an explicit exec-prefix keeps the library in libdir, not in /lib
	econf --exec-prefix="${EPREFIX}"/usr
}

src_install() {
	default
	find "${ED}" -name '*.la' -delete || die
}
