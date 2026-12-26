# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Stricter gofmt"
HOMEPAGE="https://github.com/mvdan/gofumpt"

EGO_SUM=(
	"golang.org/x/mod v0.40.0"
	"golang.org/x/mod v0.40.0/go.mod"
	"golang.org/x/sync v0.22.0"
	"golang.org/x/sync v0.22.0/go.mod"
	"golang.org/x/tools v0.49.0"
	"golang.org/x/tools v0.49.0/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/mvdan/gofumpt/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="BSD"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD BSD-2 ISC MIT MPL-2.0"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.26.0
"

src_compile() {
	mkdir bin || die
	ego build -o bin/ .
}

src_install() {
	dobin bin/*
	einstalldocs
}
