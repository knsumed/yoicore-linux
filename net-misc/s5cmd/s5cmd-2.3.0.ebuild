# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Fast parallel tool for S3 and local files"
HOMEPAGE="https://github.com/peak/s5cmd"

SRC_URI="
	https://github.com/peak/s5cmd/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD BSD-2 MPL-2.0"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.20
"

src_compile() {
	mkdir -p "${S}"/bin || die
	ego build -o "${S}"/bin/${PN} -ldflags "-X github.com/peak/s5cmd/v2/version.Version=v${PV}" .
}

src_install() {
	dobin bin/*
	einstalldocs
}
