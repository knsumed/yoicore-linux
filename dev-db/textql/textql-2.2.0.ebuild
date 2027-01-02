# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Run SQL on CSV files and other structured text"
HOMEPAGE="https://github.com/dinedal/textql"

EGO_SUM=(
	"github.com/mattn/go-runewidth v0.0.9"
	"github.com/mattn/go-runewidth v0.0.9/go.mod"
	"github.com/mattn/go-sqlite3 v1.14.55"
	"github.com/mattn/go-sqlite3 v1.14.55/go.mod"
	"github.com/olekukonko/tablewriter v0.0.5"
	"github.com/olekukonko/tablewriter v0.0.5/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/dinedal/textql/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.26.0
"

src_compile() {
	ego build -o textql
}

src_install() {
	dobin textql
	doman man/textql.1
	einstalldocs
}
