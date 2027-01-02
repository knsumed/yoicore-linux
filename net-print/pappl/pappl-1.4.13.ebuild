# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="a simple C-based framework/library for developing CUPS Printer Applications"
HOMEPAGE="https://www.msweet.org/pappl"
SRC_URI="
	https://github.com/michaelrsweet/pappl/releases/download/v${PV}/pappl-${PV}.tar.gz
"

LICENSE="Apache-2.0-with-LLVM-exceptions"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/openssl:=
	media-libs/libjpeg-turbo:=
	media-libs/libpng:=
	net-dns/avahi
	net-print/cups
	sys-libs/pam
	virtual/libusb:1
	virtual/zlib:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"
