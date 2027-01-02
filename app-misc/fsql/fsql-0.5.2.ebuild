# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Search for files with SQL-like queries"
HOMEPAGE="https://github.com/kshvmdn/fsql"

EGO_SUM=(
	"github.com/oleiade/lane v1.0.1"
	"github.com/oleiade/lane v1.0.1/go.mod"
	"golang.org/x/crypto v0.0.0-20221012134737-56aed061732a"
	"golang.org/x/crypto v0.0.0-20221012134737-56aed061732a/go.mod"
	"golang.org/x/crypto v0.14.0"
	"golang.org/x/crypto v0.14.0/go.mod"
	"golang.org/x/sys v0.0.0-20201119102817-f84b799fce68/go.mod"
	"golang.org/x/sys v0.0.0-20210615035016-665e8c7367d1"
	"golang.org/x/sys v0.0.0-20210615035016-665e8c7367d1/go.mod"
	"golang.org/x/sys v0.14.0"
	"golang.org/x/sys v0.14.0/go.mod"
	"golang.org/x/term v0.0.0-20201126162022-7de9c90e9dd1"
	"golang.org/x/term v0.0.0-20201126162022-7de9c90e9dd1/go.mod"
	"golang.org/x/term v0.13.0"
	"golang.org/x/term v0.13.0/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/kshvmdn/fsql/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="MIT"
# Dependent module licenses
LICENSE+=" BSD"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.21
"

src_compile() {
	ego build -o bin/fsql ./cmd/fsql
}

src_install() {
	dobin bin/*
	einstalldocs
}
