# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Small, easy-to-configure FTP server"
HOMEPAGE="http://bftpd.sourceforge.net"
SRC_URI="
	https://downloads.sourceforge.net/bftpd/bftpd-${PV}.tar.gz
"
S="${WORKDIR}/bftpd"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	sys-libs/pam
	virtual/libcrypt:=
	virtual/zlib:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_configure() {
	econf --enable-pam --enable-libz
}
