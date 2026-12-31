# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Shell parser, formatter and interpreter"
HOMEPAGE="https://github.com/mvdan/sh"

EGO_SUM=(
	"github.com/google/renameio/v2 v2.0.2"
	"github.com/google/renameio/v2 v2.0.2/go.mod"
	"github.com/rogpeppe/go-internal v1.16.0"
	"github.com/rogpeppe/go-internal v1.16.0/go.mod"
	"golang.org/x/sys v0.50.0"
	"golang.org/x/sys v0.50.0/go.mod"
	"golang.org/x/term v0.48.0"
	"golang.org/x/term v0.48.0/go.mod"
	"mvdan.cc/editorconfig v0.3.0"
	"mvdan.cc/editorconfig v0.3.0/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/mvdan/sh/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"
S="${WORKDIR}/sh-${PV}"

LICENSE="BSD"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD BSD-2 ISC MIT MPL-2.0"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.26.0
	app-text/scdoc
"

src_compile() {
	mkdir bin || die
	ego build -o bin/ -ldflags "-X main.version=v${PV}" ./cmd/shfmt
	scdoc < cmd/shfmt/shfmt.1.scd > shfmt.1 || die
}

src_install() {
	dobin bin/*
	doman shfmt.1
	einstalldocs
}
