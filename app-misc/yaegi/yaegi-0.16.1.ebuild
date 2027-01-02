# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Yet another Elegant Go Interpreter"
HOMEPAGE="https://github.com/containous/yaegi"

SRC_URI="
	https://github.com/traefik/yaegi/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.21
"

src_compile() {
	mkdir -p "${S}"/bin || die
	ego build -o "${S}"/bin/${PN} ./cmd/yaegi
}

src_install() {
	dobin bin/*
	einstalldocs
}
