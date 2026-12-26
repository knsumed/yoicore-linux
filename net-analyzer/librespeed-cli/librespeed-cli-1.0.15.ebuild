# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Command line client of the LibreSpeed speed test"
HOMEPAGE="https://github.com/librespeed/speedtest-cli"

EGO_SUM=(
	"github.com/briandowns/spinner v1.23.2"
	"github.com/briandowns/spinner v1.23.2/go.mod"
	"github.com/cpuguy83/go-md2man/v2 v2.0.7"
	"github.com/cpuguy83/go-md2man/v2 v2.0.7/go.mod"
	"github.com/fatih/color v1.17.0"
	"github.com/fatih/color v1.17.0/go.mod"
	"github.com/gocarina/gocsv v0.0.0-20240520201108-78e41c74b4b1"
	"github.com/gocarina/gocsv v0.0.0-20240520201108-78e41c74b4b1/go.mod"
	"github.com/google/uuid v1.6.0"
	"github.com/google/uuid v1.6.0/go.mod"
	"github.com/mattn/go-colorable v0.1.13"
	"github.com/mattn/go-colorable v0.1.13/go.mod"
	"github.com/mattn/go-isatty v0.0.16/go.mod"
	"github.com/mattn/go-isatty v0.0.20"
	"github.com/mattn/go-isatty v0.0.20/go.mod"
	"github.com/prometheus-community/pro-bing v0.9.1"
	"github.com/prometheus-community/pro-bing v0.9.1/go.mod"
	"github.com/russross/blackfriday/v2 v2.1.0"
	"github.com/russross/blackfriday/v2 v2.1.0/go.mod"
	"github.com/urfave/cli/v2 v2.27.7"
	"github.com/urfave/cli/v2 v2.27.7/go.mod"
	"github.com/xrash/smetrics v0.0.0-20240521201337-686a1a2994c1"
	"github.com/xrash/smetrics v0.0.0-20240521201337-686a1a2994c1/go.mod"
	"golang.org/x/net v0.57.0"
	"golang.org/x/net v0.57.0/go.mod"
	"golang.org/x/sync v0.21.0"
	"golang.org/x/sync v0.21.0/go.mod"
	"golang.org/x/sys v0.0.0-20220811171246-fbc7d0a398ab/go.mod"
	"golang.org/x/sys v0.50.0"
	"golang.org/x/sys v0.50.0/go.mod"
	"golang.org/x/sys v0.6.0/go.mod"
	"golang.org/x/term v0.45.0"
	"golang.org/x/term v0.45.0/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/librespeed/speedtest-cli/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"
S="${WORKDIR}/speedtest-cli-${PV}"

LICENSE="LGPL-3"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD BSD-2 MIT"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.26.0
"

src_compile() {
	ego build -o librespeed-cli
}

src_install() {
	dobin librespeed-cli
	einstalldocs
}
