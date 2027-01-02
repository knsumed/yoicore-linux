# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake

DESCRIPTION="Lightweight, portable, C-language-based SSL/TLS library"
HOMEPAGE="https://www.wolfssl.com"
SRC_URI="
	https://github.com/wolfSSL/wolfssl/archive/refs/tags/v${PV}-stable.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/wolfssl-${PV}-stable"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

src_configure() {
	local mycmakeargs=(
		-DBUILD_SHARED_LIBS=ON
		-DWOLFSSL_EXAMPLES=no
		-DWOLFSSL_CRYPT_TESTS=no
		-DWOLFSSL_REPRODUCIBLE_BUILD=yes
	)
	cmake_src_configure
}
