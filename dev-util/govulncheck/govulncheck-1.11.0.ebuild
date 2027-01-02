# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Database client and tools for the Go vulnerability database"
HOMEPAGE="https://github.com/golang/vuln"

EGO_SUM=(
	"github.com/google/go-cmdtest v0.4.1-0.20220921163831-55ab3332a786"
	"github.com/google/go-cmdtest v0.4.1-0.20220921163831-55ab3332a786/go.mod"
	"github.com/google/go-cmp v0.3.1/go.mod"
	"github.com/google/go-cmp v0.6.0"
	"github.com/google/go-cmp v0.6.0/go.mod"
	"github.com/google/renameio v0.1.0"
	"github.com/google/renameio v0.1.0/go.mod"
	"golang.org/x/mod v0.44.0"
	"golang.org/x/mod v0.44.0/go.mod"
	"golang.org/x/sync v0.25.0"
	"golang.org/x/sync v0.25.0/go.mod"
	"golang.org/x/sys v0.51.0"
	"golang.org/x/sys v0.51.0/go.mod"
	"golang.org/x/telemetry v0.0.0-20261209163622-71384a4e5764"
	"golang.org/x/telemetry v0.0.0-20261209163622-71384a4e5764/go.mod"
	"golang.org/x/tools v0.54.0"
	"golang.org/x/tools v0.54.0/go.mod"
	"golang.org/x/tools/go/expect v0.1.1-deprecated"
	"golang.org/x/tools/go/expect v0.1.1-deprecated/go.mod"
	"golang.org/x/tools/go/packages/packagestest v0.1.1-deprecated"
	"golang.org/x/tools/go/packages/packagestest v0.1.1-deprecated/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/golang/vuln/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"
S="${WORKDIR}/vuln-${PV}"

LICENSE="BSD"
# Dependent module licenses
LICENSE+=" Apache-2.0"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.26.0
"

src_compile() {
	mkdir -p "${S}"/bin || die
	ego build -o "${S}"/bin/${PN} ./cmd/govulncheck
}

src_install() {
	dobin bin/*
	einstalldocs
}
