# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit toolchain-funcs

DESCRIPTION="Set of tools to generate plainmasterkeys (rainbowtables) and hashes for hashcat and John the Ripper"
HOMEPAGE="https://github.com/ZerBea/hcxkeys"
SRC_URI="
	https://github.com/ZerBea/hcxkeys/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/openssl:=
	virtual/opencl
"
RDEPEND="${DEPEND}"
BDEPEND="
	dev-util/opencl-headers
"

src_compile() {
	tc-export CC CXX PKG_CONFIG
	emake CC="${CC}" CXX="${CXX}"
}

src_install() {
	emake DESTDIR="${D}" PREFIX="${EPREFIX}/usr" install
	einstalldocs
}
