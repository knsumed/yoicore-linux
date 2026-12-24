# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Plain text note-taking assistant"
HOMEPAGE="https://github.com/zk-org/zk"

EGO_SUM=(
	"github.com/AlecAivazis/survey/v2 v2.3.4"
	"github.com/AlecAivazis/survey/v2 v2.3.4/go.mod"
	"github.com/alecthomas/kong v0.5.0"
	"github.com/alecthomas/kong v0.5.0/go.mod"
	"github.com/aymerick/raymond v2.0.2+incompatible"
	"github.com/aymerick/raymond v2.0.2+incompatible/go.mod"
	"github.com/bmatcuk/doublestar/v4 v4.0.2"
	"github.com/bmatcuk/doublestar/v4 v4.0.2/go.mod"
	"github.com/fatih/color v1.13.0"
	"github.com/fatih/color v1.13.0/go.mod"
	"github.com/gorilla/websocket v1.5.0"
	"github.com/gorilla/websocket v1.5.0/go.mod"
	"github.com/gosimple/slug v1.12.0"
	"github.com/gosimple/slug v1.12.0/go.mod"
	"github.com/gosimple/unidecode v1.0.1"
	"github.com/gosimple/unidecode v1.0.1/go.mod"
	"github.com/kballard/go-shellquote v0.0.0-20180428030007-95032a82bc51"
	"github.com/kballard/go-shellquote v0.0.0-20180428030007-95032a82bc51/go.mod"
	"github.com/lestrrat-go/strftime v1.1.1"
	"github.com/lestrrat-go/strftime v1.1.1/go.mod"
	"github.com/mattn/go-colorable v0.1.12"
	"github.com/mattn/go-colorable v0.1.12/go.mod"
	"github.com/mattn/go-isatty v0.0.14"
	"github.com/mattn/go-isatty v0.0.14/go.mod"
	"github.com/mattn/go-runewidth v0.0.13"
	"github.com/mattn/go-runewidth v0.0.13/go.mod"
	"github.com/mattn/go-sqlite3 v1.14.22"
	"github.com/mattn/go-sqlite3 v1.14.22/go.mod"
	"github.com/mgutz/ansi v0.0.0-20200706080929-d51e80ef957d"
	"github.com/mgutz/ansi v0.0.0-20200706080929-d51e80ef957d/go.mod"
	"github.com/mitchellh/colorstring v0.0.0-20190213212951-d06e56a500db"
	"github.com/mitchellh/colorstring v0.0.0-20190213212951-d06e56a500db/go.mod"
	"github.com/mvdan/xurls v1.1.0"
	"github.com/mvdan/xurls v1.1.0/go.mod"
	"github.com/pelletier/go-toml v1.9.5"
	"github.com/pelletier/go-toml v1.9.5/go.mod"
	"github.com/petermattis/goid v0.0.0-20220526132513-07eaf5d0b9f4"
	"github.com/petermattis/goid v0.0.0-20220526132513-07eaf5d0b9f4/go.mod"
	"github.com/pkg/errors v0.9.1"
	"github.com/pkg/errors v0.9.1/go.mod"
	"github.com/relvacode/iso8601 v1.1.0"
	"github.com/relvacode/iso8601 v1.1.0/go.mod"
	"github.com/rivo/uniseg v0.2.0"
	"github.com/rivo/uniseg v0.2.0/go.mod"
	"github.com/rvflash/elapsed v0.2.0"
	"github.com/rvflash/elapsed v0.2.0/go.mod"
	"github.com/sasha-s/go-deadlock v0.3.1"
	"github.com/sasha-s/go-deadlock v0.3.1/go.mod"
	"github.com/schollz/progressbar/v3 v3.8.6"
	"github.com/schollz/progressbar/v3 v3.8.6/go.mod"
	"github.com/sourcegraph/jsonrpc2 v0.1.0"
	"github.com/sourcegraph/jsonrpc2 v0.1.0/go.mod"
	"github.com/tj/go-naturaldate v1.3.0"
	"github.com/tj/go-naturaldate v1.3.0/go.mod"
	"github.com/tliron/glsp v0.1.1"
	"github.com/tliron/glsp v0.1.1/go.mod"
	"github.com/tliron/go-kutil v0.1.59"
	"github.com/tliron/go-kutil v0.1.59/go.mod"
	"github.com/yuin/goldmark v1.8.1"
	"github.com/yuin/goldmark v1.8.1/go.mod"
	"github.com/yuin/goldmark-meta v1.1.0"
	"github.com/yuin/goldmark-meta v1.1.0/go.mod"
	"github.com/zchee/color/v2 v2.0.6"
	"github.com/zchee/color/v2 v2.0.6/go.mod"
	"golang.org/x/crypto v0.52.0"
	"golang.org/x/crypto v0.52.0/go.mod"
	"golang.org/x/sync v0.20.0"
	"golang.org/x/sync v0.20.0/go.mod"
	"golang.org/x/sys v0.45.0"
	"golang.org/x/sys v0.45.0/go.mod"
	"golang.org/x/term v0.43.0"
	"golang.org/x/term v0.43.0/go.mod"
	"golang.org/x/text v0.37.0"
	"golang.org/x/text v0.37.0/go.mod"
	"gopkg.in/djherbis/times.v1 v1.3.0"
	"gopkg.in/djherbis/times.v1 v1.3.0/go.mod"
	"gopkg.in/yaml.v2 v2.4.0"
	"gopkg.in/yaml.v2 v2.4.0/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/zk-org/zk/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="GPL-3"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD BSD-2 ISC MIT MPL-2.0"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.25.0
"

src_compile() {
	mkdir bin || die
	ego build -o bin/ .
}

src_install() {
	dobin bin/*
	einstalldocs
}
