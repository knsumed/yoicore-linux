# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools

DESCRIPTION="Mount Amazon S3 compatible buckets"
HOMEPAGE="https://github.com/s3fs-fuse/s3fs-fuse"
SRC_URI="https://github.com/s3fs-fuse/s3fs-fuse/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-misc/mime-types
	dev-libs/libxml2:2=
	dev-libs/openssl:=
	net-misc/curl
	sys-fs/fuse:=
"
DEPEND="
	${RDEPEND}
"
BDEPEND="
	virtual/pkgconfig
"

src_prepare() {
	default
	eautoreconf
}

src_configure() {
	econf --with-openssl
}
