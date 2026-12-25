# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="A tool to verify that your files are in harmony with your .editorconfig"
HOMEPAGE="https://github.com/editorconfig-checker/editorconfig-checker"

EGO_SUM=(
	"github.com/creack/pty v1.1.9/go.mod"
	"github.com/davecgh/go-spew v1.1.0/go.mod"
	"github.com/davecgh/go-spew v1.1.1"
	"github.com/davecgh/go-spew v1.1.1/go.mod"
	"github.com/editorconfig/editorconfig-core-go/v2 v2.6.5"
	"github.com/editorconfig/editorconfig-core-go/v2 v2.6.5/go.mod"
	"github.com/gabriel-vasile/mimetype v1.4.16"
	"github.com/gabriel-vasile/mimetype v1.4.16/go.mod"
	"github.com/gkampitakis/ciinfo v0.3.5"
	"github.com/gkampitakis/ciinfo v0.3.5/go.mod"
	"github.com/gkampitakis/go-snaps v0.5.26"
	"github.com/gkampitakis/go-snaps v0.5.26/go.mod"
	"github.com/goccy/go-yaml v1.19.2"
	"github.com/goccy/go-yaml v1.19.2/go.mod"
	"github.com/google/go-cmp v0.7.0"
	"github.com/google/go-cmp v0.7.0/go.mod"
	"github.com/kr/pretty v0.1.0/go.mod"
	"github.com/kr/pretty v0.3.1"
	"github.com/kr/pretty v0.3.1/go.mod"
	"github.com/kr/pty v1.1.1/go.mod"
	"github.com/kr/text v0.1.0/go.mod"
	"github.com/kr/text v0.2.0"
	"github.com/kr/text v0.2.0/go.mod"
	"github.com/maruel/natural v1.3.0"
	"github.com/maruel/natural v1.3.0/go.mod"
	"github.com/pkg/diff v0.0.0-20210226163009-20ebb0f2a09e/go.mod"
	"github.com/pmezard/go-difflib v1.0.0"
	"github.com/pmezard/go-difflib v1.0.0/go.mod"
	"github.com/rogpeppe/go-internal v1.9.0/go.mod"
	"github.com/rogpeppe/go-internal v1.16.0"
	"github.com/rogpeppe/go-internal v1.16.0/go.mod"
	"github.com/sergi/go-diff v1.4.5"
	"github.com/sergi/go-diff v1.4.5/go.mod"
	"github.com/stretchr/objx v0.1.0/go.mod"
	"github.com/stretchr/objx v0.4.0/go.mod"
	"github.com/stretchr/objx v0.5.0/go.mod"
	"github.com/stretchr/objx v0.5.2/go.mod"
	"github.com/stretchr/testify v1.4.0/go.mod"
	"github.com/stretchr/testify v1.7.1/go.mod"
	"github.com/stretchr/testify v1.8.0/go.mod"
	"github.com/stretchr/testify v1.8.4/go.mod"
	"github.com/stretchr/testify v1.11.1"
	"github.com/stretchr/testify v1.11.1/go.mod"
	"github.com/tidwall/gjson v1.21.3"
	"github.com/tidwall/gjson v1.21.3/go.mod"
	"github.com/tidwall/match v1.2.0"
	"github.com/tidwall/match v1.2.0/go.mod"
	"github.com/tidwall/pretty v1.3.1"
	"github.com/tidwall/pretty v1.3.1/go.mod"
	"github.com/tidwall/sjson v1.2.12"
	"github.com/tidwall/sjson v1.2.12/go.mod"
	"github.com/wlynxg/chardet v1.0.5"
	"github.com/wlynxg/chardet v1.0.5/go.mod"
	"golang.org/x/mod v0.44.0"
	"golang.org/x/mod v0.44.0/go.mod"
	"golang.org/x/text v0.45.0"
	"golang.org/x/text v0.45.0/go.mod"
	"gopkg.in/check.v1 v0.0.0-20161208181325-20d25e280405/go.mod"
	"gopkg.in/check.v1 v1.0.0-20190902080502-41f04d3bba15/go.mod"
	"gopkg.in/ini.v1 v1.68.0"
	"gopkg.in/ini.v1 v1.68.0/go.mod"
	"gopkg.in/yaml.v2 v2.2.2/go.mod"
	"gopkg.in/yaml.v2 v2.4.0/go.mod"
	"gopkg.in/yaml.v3 v3.0.0-20200313102051-9f266ea9e77c/go.mod"
	"gopkg.in/yaml.v3 v3.0.1"
	"gopkg.in/yaml.v3 v3.0.1/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/editorconfig-checker/editorconfig-checker/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="MIT"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD ISC"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.26.0
"

src_compile() {
	mkdir -p "${S}"/bin || die
	ego build -o "${S}"/bin/${PN} ./cmd/editorconfig-checker
}

src_install() {
	dobin bin/*
	einstalldocs
}
