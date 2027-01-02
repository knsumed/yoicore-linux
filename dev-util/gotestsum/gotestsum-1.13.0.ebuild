# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="go test runner with output optimized for humans"
HOMEPAGE="https://github.com/gotestyourself/gotestsum"

EGO_SUM=(
	"github.com/bitfield/gotestdox v0.2.2"
	"github.com/bitfield/gotestdox v0.2.2/go.mod"
	"github.com/dnephin/pflag v1.0.7"
	"github.com/dnephin/pflag v1.0.7/go.mod"
	"github.com/fatih/color v1.18.0"
	"github.com/fatih/color v1.18.0/go.mod"
	"github.com/fsnotify/fsnotify v1.9.0"
	"github.com/fsnotify/fsnotify v1.9.0/go.mod"
	"github.com/google/shlex v0.0.0-20191202100458-e7afc7fbc510"
	"github.com/google/shlex v0.0.0-20191202100458-e7afc7fbc510/go.mod"
	"github.com/mattn/go-colorable v0.1.13"
	"github.com/mattn/go-colorable v0.1.13/go.mod"
	"github.com/mattn/go-isatty v0.0.20"
	"github.com/mattn/go-isatty v0.0.20/go.mod"
	"golang.org/x/mod v0.27.0"
	"golang.org/x/mod v0.27.0/go.mod"
	"golang.org/x/sync v0.17.0"
	"golang.org/x/sync v0.17.0/go.mod"
	"golang.org/x/sys v0.36.0"
	"golang.org/x/sys v0.36.0/go.mod"
	"golang.org/x/term v0.35.0"
	"golang.org/x/term v0.35.0/go.mod"
	"golang.org/x/text v0.17.0"
	"golang.org/x/text v0.17.0/go.mod"
	"golang.org/x/tools v0.36.0"
	"golang.org/x/tools v0.36.0/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/gotestyourself/gotestsum/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="Apache-2.0"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD BSD-2 ISC MIT MPL-2.0"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.24.0
"

src_compile() {
	mkdir bin || die
	ego build -o bin/ .
}

src_install() {
	dobin bin/*
	einstalldocs
}
