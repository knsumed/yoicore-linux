# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="DNS over HTTPS client of NextDNS"
HOMEPAGE="https://github.com/nextdns/nextdns"

EGO_SUM=(
	"github.com/cespare/xxhash/v2 v2.3.0"
	"github.com/cespare/xxhash/v2 v2.3.0/go.mod"
	"github.com/davecgh/go-spew v1.1.1"
	"github.com/davecgh/go-spew v1.1.1/go.mod"
	"github.com/denisbrodbeck/machineid v1.0.1"
	"github.com/denisbrodbeck/machineid v1.0.1/go.mod"
	"github.com/dgraph-io/ristretto/v2 v2.4.2"
	"github.com/dgraph-io/ristretto/v2 v2.4.2/go.mod"
	"github.com/dgryski/go-farm v0.0.0-20240924180020-3414d57e47da"
	"github.com/dgryski/go-farm v0.0.0-20240924180020-3414d57e47da/go.mod"
	"github.com/dustin/go-humanize v1.0.1"
	"github.com/dustin/go-humanize v1.0.1/go.mod"
	"github.com/godbus/dbus/v5 v5.2.4"
	"github.com/godbus/dbus/v5 v5.2.4/go.mod"
	"github.com/hashicorp/golang-lru/v2 v2.0.7"
	"github.com/hashicorp/golang-lru/v2 v2.0.7/go.mod"
	"github.com/pmezard/go-difflib v1.0.0"
	"github.com/pmezard/go-difflib v1.0.0/go.mod"
	"github.com/stretchr/testify v1.11.1"
	"github.com/stretchr/testify v1.11.1/go.mod"
	"golang.org/x/net v0.62.0"
	"golang.org/x/net v0.62.0/go.mod"
	"golang.org/x/sys v0.49.0"
	"golang.org/x/sys v0.49.0/go.mod"
	"gopkg.in/yaml.v3 v3.0.1"
	"gopkg.in/yaml.v3 v3.0.1/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/nextdns/nextdns/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="MIT"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD BSD-2 ISC MPL-2.0"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.26.0
"

src_compile() {
	ego build -o nextdns
}

src_install() {
	dobin nextdns
	einstalldocs
}
