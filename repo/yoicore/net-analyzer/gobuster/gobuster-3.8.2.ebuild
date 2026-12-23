# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Directory, DNS and virtual host brute-forcing tool"
HOMEPAGE="https://github.com/OJ/gobuster"

EGO_SUM=(
	"github.com/cpuguy83/go-md2man/v2 v2.0.7"
	"github.com/cpuguy83/go-md2man/v2 v2.0.7/go.mod"
	"github.com/fatih/color v1.18.0"
	"github.com/fatih/color v1.18.0/go.mod"
	"github.com/google/uuid v1.6.0"
	"github.com/google/uuid v1.6.0/go.mod"
	"github.com/mattn/go-colorable v0.1.14"
	"github.com/mattn/go-colorable v0.1.14/go.mod"
	"github.com/mattn/go-isatty v0.0.20"
	"github.com/mattn/go-isatty v0.0.20/go.mod"
	"github.com/pin/tftp/v3 v3.1.0"
	"github.com/pin/tftp/v3 v3.1.0/go.mod"
	"github.com/russross/blackfriday/v2 v2.1.0"
	"github.com/russross/blackfriday/v2 v2.1.0/go.mod"
	"github.com/urfave/cli/v2 v2.27.7"
	"github.com/urfave/cli/v2 v2.27.7/go.mod"
	"github.com/xrash/smetrics v0.0.0-20250705151800-55b8f293f342"
	"github.com/xrash/smetrics v0.0.0-20250705151800-55b8f293f342/go.mod"
	"go.uber.org/automaxprocs v1.6.0"
	"go.uber.org/automaxprocs v1.6.0/go.mod"
	"golang.org/x/crypto v0.41.0"
	"golang.org/x/crypto v0.41.0/go.mod"
	"golang.org/x/net v0.43.0"
	"golang.org/x/net v0.43.0/go.mod"
	"golang.org/x/sys v0.35.0"
	"golang.org/x/sys v0.35.0/go.mod"
	"golang.org/x/term v0.34.0"
	"golang.org/x/term v0.34.0/go.mod"
	"software.sslmate.com/src/go-pkcs12 v0.6.0"
	"software.sslmate.com/src/go-pkcs12 v0.6.0/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/OJ/gobuster/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="Apache-2.0"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD BSD-2 ISC MIT MPL-2.0"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.25
"

src_compile() {
	mkdir bin || die
	ego build -o bin/ .
}

src_install() {
	dobin bin/*
	einstalldocs
}
