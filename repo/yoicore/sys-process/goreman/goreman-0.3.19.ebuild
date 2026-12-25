# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Procfile based process manager"
HOMEPAGE="https://github.com/mattn/goreman"

EGO_SUM=(
	"github.com/joho/godotenv v1.5.1"
	"github.com/joho/godotenv v1.5.1/go.mod"
	"github.com/mattn/go-colorable v0.1.15"
	"github.com/mattn/go-colorable v0.1.15/go.mod"
	"github.com/mattn/go-isatty v0.0.22"
	"github.com/mattn/go-isatty v0.0.22/go.mod"
	"golang.org/x/sys v0.46.0"
	"golang.org/x/sys v0.46.0/go.mod"
	"gopkg.in/check.v1 v0.0.0-20161208181325-20d25e280405"
	"gopkg.in/check.v1 v0.0.0-20161208181325-20d25e280405/go.mod"
	"gopkg.in/yaml.v3 v3.0.1"
	"gopkg.in/yaml.v3 v3.0.1/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/mattn/goreman/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="MIT"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD BSD-2"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.25.0
"

src_compile() {
	ego build -o goreman
}

src_install() {
	dobin goreman
	einstalldocs
}
