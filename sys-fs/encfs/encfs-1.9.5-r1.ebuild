# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Encrypted filesystem in user-space"
HOMEPAGE="https://vgough.github.io/encfs"
SRC_URI="
	https://github.com/vgough/encfs/releases/download/v${PV}/encfs-${PV}.tar.gz
"

LICENSE="GPL-3+ LGPL-3+"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/openssl:=
	dev-libs/tinyxml2:=
	sys-fs/fuse:0=
"
RDEPEND="
	${DEPEND}
	dev-lang/perl
"
BDEPEND="
	dev-lang/perl
	sys-devel/gettext
	virtual/pkgconfig
"

src_configure() {
	local mycmakeargs=(
		-DCMAKE_POLICY_VERSION_MINIMUM=3.5
		-DBUILD_SHARED_LIBS=OFF # libencfs is not installed
		-DBUILD_UNIT_TESTS=OFF
		-DUSE_INTERNAL_TINYXML=OFF
	)
	cmake_src_configure
}

pkg_postinst() {
	elog "EncFS is no longer developed and has known weaknesses:"
	elog "prefer app-crypt/gocryptfs for new directories."
}
