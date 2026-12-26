# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Makes JSON greppable"
HOMEPAGE="https://github.com/tomnomnom/gron"

EGO_SUM=(
	"github.com/fatih/color v1.7.0"
	"github.com/fatih/color v1.7.0/go.mod"
	"github.com/mattn/go-colorable v0.0.9"
	"github.com/mattn/go-colorable v0.0.9/go.mod"
	"github.com/mattn/go-isatty v0.0.4"
	"github.com/mattn/go-isatty v0.0.4/go.mod"
	"github.com/nwidger/jsoncolor v0.0.0-20170215171346-75a6de4340e5"
	"github.com/nwidger/jsoncolor v0.0.0-20170215171346-75a6de4340e5/go.mod"
	"github.com/pkg/errors v0.8.0"
	"github.com/pkg/errors v0.8.0/go.mod"
	"golang.org/x/sys v0.0.0-20220412211240-33da011f77ad"
	"golang.org/x/sys v0.0.0-20220412211240-33da011f77ad/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/tomnomnom/gron/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="MIT"
# Dependent module licenses
LICENSE+=" BSD BSD-2"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.15
"

src_compile() {
	mkdir "${T}"/bin || die
	ego build -o "${T}"/bin/${PN} .
}

src_install() {
	dobin "${T}"/bin/*
	einstalldocs
}
