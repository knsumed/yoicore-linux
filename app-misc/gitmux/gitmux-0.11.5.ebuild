# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Git status in the tmux status bar"
HOMEPAGE="https://github.com/arl/gitmux"

EGO_SUM=(
	"github.com/arl/gitstatus v0.7.0"
	"github.com/arl/gitstatus v0.7.0/go.mod"
	"github.com/kr/pretty v0.1.0"
	"github.com/kr/pretty v0.1.0/go.mod"
	"github.com/kr/pty v1.1.1/go.mod"
	"github.com/kr/text v0.1.0"
	"github.com/kr/text v0.1.0/go.mod"
	"github.com/rogpeppe/go-internal v1.14.1"
	"github.com/rogpeppe/go-internal v1.14.1/go.mod"
	"golang.org/x/exp v0.0.0-20230210204819-062eb4c674ab"
	"golang.org/x/exp v0.0.0-20230210204819-062eb4c674ab/go.mod"
	"golang.org/x/sys v0.34.0"
	"golang.org/x/sys v0.34.0/go.mod"
	"golang.org/x/tools v0.35.0"
	"golang.org/x/tools v0.35.0/go.mod"
	"gopkg.in/check.v1 v0.0.0-20161208181325-20d25e280405/go.mod"
	"gopkg.in/check.v1 v1.0.0-20180628173108-788fd7840127"
	"gopkg.in/check.v1 v1.0.0-20180628173108-788fd7840127/go.mod"
	"gopkg.in/yaml.v3 v3.0.1"
	"gopkg.in/yaml.v3 v3.0.1/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/arl/gitmux/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="MIT"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD BSD-2"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-vcs/git
"
BDEPEND="
	>=dev-lang/go-1.24
"

src_compile() {
	ego build -o gitmux
}

src_install() {
	dobin gitmux
	einstalldocs
}
