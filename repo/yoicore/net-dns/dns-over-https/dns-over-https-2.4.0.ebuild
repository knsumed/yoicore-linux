# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Client and server software to query DNS over HTTPS, using Google DNS-over-HTTPS protocol"
HOMEPAGE="https://github.com/m13253/dns-over-https"

EGO_SUM=(
	"github.com/BurntSushi/toml v1.6.0"
	"github.com/BurntSushi/toml v1.6.0/go.mod"
	"github.com/felixge/httpsnoop v1.1.0"
	"github.com/felixge/httpsnoop v1.1.0/go.mod"
	"github.com/gorilla/handlers v1.5.2"
	"github.com/gorilla/handlers v1.5.2/go.mod"
	"github.com/infobloxopen/go-trees v0.0.0-20221216143356-66ceba885ebc"
	"github.com/infobloxopen/go-trees v0.0.0-20221216143356-66ceba885ebc/go.mod"
	"github.com/miekg/dns v1.1.73"
	"github.com/miekg/dns v1.1.73/go.mod"
	"github.com/pmezard/go-difflib v1.0.0/go.mod"
	"golang.org/x/net v0.61.0"
	"golang.org/x/net v0.61.0/go.mod"
	"golang.org/x/sys v0.49.0"
	"golang.org/x/sys v0.49.0/go.mod"
	"golang.org/x/text v0.43.0"
	"golang.org/x/text v0.43.0/go.mod"
	"gopkg.in/check.v1 v0.0.0-20161208181325-20d25e280405/go.mod"
	"gopkg.in/yaml.v2 v2.3.0/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/m13253/dns-over-https/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="MIT"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.26.0
"

src_compile() {
	mkdir "${T}"/bin || die
	ego build -o "${T}"/bin/ ./doh-client ./doh-server
}

src_install() {
	dobin "${T}"/bin/*
	einstalldocs
}
