# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="291ed09a07bfbeee728e8da89f86c4dc1878958f"

inherit go-module

DESCRIPTION="Stock market tracker for the terminal"
HOMEPAGE="https://github.com/mop-tracker/mop"

EGO_SUM=(
	"github.com/Knetic/govaluate v3.0.0+incompatible"
	"github.com/Knetic/govaluate v3.0.0+incompatible/go.mod"
	"github.com/eiannone/keyboard v0.0.0-20200508000154-caf4b762e807"
	"github.com/eiannone/keyboard v0.0.0-20200508000154-caf4b762e807/go.mod"
	"github.com/mattn/go-runewidth v0.0.13"
	"github.com/mattn/go-runewidth v0.0.13/go.mod"
	"github.com/mattn/go-runewidth v0.0.9/go.mod"
	"github.com/nsf/termbox-go v1.1.1"
	"github.com/nsf/termbox-go v1.1.1/go.mod"
	"github.com/rivo/uniseg v0.2.0"
	"github.com/rivo/uniseg v0.2.0/go.mod"
	"golang.org/x/sys v0.1.0"
	"golang.org/x/sys v0.1.0/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/mop-tracker/mop/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"
S="${WORKDIR}/mop-${COMMIT}"

LICENSE="MIT"
# Dependent module licenses
LICENSE+=" BSD"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.15
"

src_compile() {
	ego build -o bin/mop ./cmd/mop
}

src_install() {
	dobin bin/*
	einstalldocs
}
