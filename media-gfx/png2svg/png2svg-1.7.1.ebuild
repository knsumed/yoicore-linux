# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Convert small PNG images to SVG Tiny 1.2"
HOMEPAGE="https://github.com/xyproto/png2svg"

SRC_URI="
	https://github.com/xyproto/png2svg/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="BSD"
# Dependent module licenses
LICENSE+=" BSD-2 MIT"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.25.1
"

src_compile() {
	mkdir -p "${S}"/bin || die
	ego build -o "${S}"/bin/${PN} ./cmd/png2svg
}

src_install() {
	dobin bin/*
	einstalldocs
}
