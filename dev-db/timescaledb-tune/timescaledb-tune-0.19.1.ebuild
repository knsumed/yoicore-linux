# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="A tool for tuning TimescaleDB for better performance"
HOMEPAGE="https://github.com/timescale/timescaledb-tune"

EGO_SUM=(
	"github.com/fatih/color v1.19.0"
	"github.com/fatih/color v1.19.0/go.mod"
	"github.com/mattn/go-colorable v0.1.16"
	"github.com/mattn/go-colorable v0.1.16/go.mod"
	"github.com/mattn/go-isatty v0.0.24"
	"github.com/mattn/go-isatty v0.0.24/go.mod"
	"github.com/pbnjay/memory v0.0.0-20210728143218-7b4eea64cf58"
	"github.com/pbnjay/memory v0.0.0-20210728143218-7b4eea64cf58/go.mod"
	"golang.org/x/sys v0.50.0"
	"golang.org/x/sys v0.50.0/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/timescale/timescaledb-tune/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="Apache-2.0"
# Dependent module licenses
LICENSE+=" BSD MIT"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.27.3
"

src_compile() {
	mkdir -p "${S}"/bin || die
	ego build -o "${S}"/bin/${PN} ./cmd/timescaledb-tune
}

src_install() {
	dobin bin/*
	einstalldocs
}
