# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Minimal weather in the terminal"
HOMEPAGE="https://github.com/ashish0kumar/stormy"

EGO_SUM=(
	"github.com/BurntSushi/toml v1.5.0"
	"github.com/BurntSushi/toml v1.5.0/go.mod"
	"github.com/fatih/color v1.18.0"
	"github.com/fatih/color v1.18.0/go.mod"
	"github.com/k0kubun/go-ansi v0.0.0-20180517002512-3bf9e2903213"
	"github.com/k0kubun/go-ansi v0.0.0-20180517002512-3bf9e2903213/go.mod"
	"github.com/mattn/go-colorable v0.1.14"
	"github.com/mattn/go-colorable v0.1.14/go.mod"
	"github.com/mattn/go-isatty v0.0.20"
	"github.com/mattn/go-isatty v0.0.20/go.mod"
	"golang.org/x/sys v0.34.0"
	"golang.org/x/sys v0.34.0/go.mod"
	"golang.org/x/sys v0.6.0/go.mod"
	"golang.org/x/term v0.33.0"
	"golang.org/x/term v0.33.0/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/ashish0kumar/stormy/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="MIT"
# Dependent module licenses
LICENSE+=" BSD"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.23.0
"

src_compile() {
	ego build -o stormy -ldflags "-X main.version=${PV}"
}

src_install() {
	dobin stormy
	einstalldocs
}
