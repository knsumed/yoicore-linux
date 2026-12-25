# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module shell-completion

DESCRIPTION="Session manager and task runner for tmux"
HOMEPAGE="https://github.com/ivaaaan/smug"

EGO_SUM=(
	"github.com/spf13/pflag v1.0.10"
	"github.com/spf13/pflag v1.0.10/go.mod"
	"gopkg.in/check.v1 v0.0.0-20161208181325-20d25e280405"
	"gopkg.in/check.v1 v0.0.0-20161208181325-20d25e280405/go.mod"
	"gopkg.in/yaml.v3 v3.0.1"
	"gopkg.in/yaml.v3 v3.0.1/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/ivaaaan/smug/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="MIT"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD BSD-2"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-misc/tmux
"
BDEPEND="
	>=dev-lang/go-1.26
"

src_compile() {
	ego build -o smug -ldflags "-X main.version=${PV}"
}

src_install() {
	dobin smug
	newbashcomp completion/smug.bash smug
	dofishcomp completion/smug.fish
	einstalldocs
}
