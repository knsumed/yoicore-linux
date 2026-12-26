# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Create and view interactive cheatsheets on the command line"
HOMEPAGE="https://github.com/cheat/cheat"

SRC_URI="
	https://github.com/cheat/cheat/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD BSD-2 ISC MIT MPL-2.0"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.26
"

src_compile() {
	mkdir bin || die
	ego build -o bin/ ./cmd/cheat
}

src_install() {
	dobin bin/*
	einstalldocs
}
