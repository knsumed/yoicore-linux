# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Like cowsay, but with randomly generated ASCII robots and color support"
HOMEPAGE="https://github.com/xyproto/botsay"

SRC_URI="
	https://github.com/xyproto/botsay/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="BSD"
# Dependent module licenses
LICENSE+=" Apache-2.0 MIT"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.25.0
"

src_compile() {
	mkdir -p "${S}"/bin || die
	ego build -o "${S}"/bin/${PN} .
}

src_install() {
	dobin bin/*
	einstalldocs
}
