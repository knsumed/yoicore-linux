# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="DNS queries over plain DNS, DoT, DoH, DoQ and DNSCrypt"
HOMEPAGE="https://github.com/ameshkov/dnslookup"

EGO_SUM=(
	"github.com/AdguardTeam/dnsproxy v0.81.4"
	"github.com/AdguardTeam/dnsproxy v0.81.4/go.mod"
	"github.com/AdguardTeam/golibs v0.35.13"
	"github.com/AdguardTeam/golibs v0.35.13/go.mod"
	"github.com/ameshkov/dnscrypt/v2 v2.4.0"
	"github.com/ameshkov/dnscrypt/v2 v2.4.0/go.mod"
	"github.com/ameshkov/dnsstamps v1.0.3"
	"github.com/ameshkov/dnsstamps v1.0.3/go.mod"
	"github.com/davecgh/go-spew v1.1.1"
	"github.com/davecgh/go-spew v1.1.1/go.mod"
	"github.com/google/go-cmp v0.7.0"
	"github.com/google/go-cmp v0.7.0/go.mod"
	"github.com/miekg/dns v1.1.72"
	"github.com/miekg/dns v1.1.72/go.mod"
	"github.com/pmezard/go-difflib v1.0.0"
	"github.com/pmezard/go-difflib v1.0.0/go.mod"
	"github.com/quic-go/qpack v0.6.0"
	"github.com/quic-go/qpack v0.6.0/go.mod"
	"github.com/quic-go/quic-go v0.59.1"
	"github.com/quic-go/quic-go v0.59.1/go.mod"
	"github.com/stretchr/testify v1.11.1"
	"github.com/stretchr/testify v1.11.1/go.mod"
	"go.uber.org/mock v0.6.0"
	"go.uber.org/mock v0.6.0/go.mod"
	"golang.org/x/crypto v0.52.0"
	"golang.org/x/crypto v0.52.0/go.mod"
	"golang.org/x/exp v0.0.0-20260529124908-c761662dc8c9"
	"golang.org/x/exp v0.0.0-20260529124908-c761662dc8c9/go.mod"
	"golang.org/x/mod v0.36.0"
	"golang.org/x/mod v0.36.0/go.mod"
	"golang.org/x/net v0.55.0"
	"golang.org/x/net v0.55.0/go.mod"
	"golang.org/x/sync v0.20.0"
	"golang.org/x/sync v0.20.0/go.mod"
	"golang.org/x/sys v0.45.0"
	"golang.org/x/sys v0.45.0/go.mod"
	"golang.org/x/text v0.37.0"
	"golang.org/x/text v0.37.0/go.mod"
	"golang.org/x/tools v0.45.0"
	"golang.org/x/tools v0.45.0/go.mod"
	"gopkg.in/yaml.v3 v3.0.1"
	"gopkg.in/yaml.v3 v3.0.1/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/ameshkov/dnslookup/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="MIT"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD ISC Unlicense"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.26.3
"

src_compile() {
	ego build -o dnslookup -ldflags "-X main.VersionString=${PV}"
}

src_install() {
	dobin dnslookup
	einstalldocs
}
