# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Lightning fast code searching made easy"
HOMEPAGE="https://github.com/hound-search/hound"

EGO_SUM=(
	"github.com/blang/semver v1.1.0"
	"github.com/blang/semver v3.5.1+incompatible"
	"github.com/blang/semver v3.5.1+incompatible/go.mod"
	"github.com/go-bindata/go-bindata v1.0.0"
	"github.com/go-bindata/go-bindata v3.1.2+incompatible"
	"github.com/go-bindata/go-bindata v3.1.2+incompatible/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/hound-search/hound/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="MIT"
# Dependent module licenses
LICENSE+=" CC0-1.0"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.13
"

src_compile() {
	mkdir -p "${S}"/bin || die
	ego build -o "${S}"/bin/ ./cmds/hound ./cmds/houndd
}

src_install() {
	dobin bin/*
	einstalldocs
}
