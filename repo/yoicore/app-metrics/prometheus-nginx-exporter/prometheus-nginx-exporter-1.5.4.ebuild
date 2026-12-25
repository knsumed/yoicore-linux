# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="NGINX Prometheus Exporter for NGINX and NGINX Plus"
HOMEPAGE="https://github.com/nginxinc/nginx-prometheus-exporter"

EGO_SUM=(
	"github.com/alecthomas/kingpin/v2 v2.4.0"
	"github.com/alecthomas/kingpin/v2 v2.4.0/go.mod"
	"github.com/alecthomas/units v0.0.0-20240927000941-0f3dac36c52b"
	"github.com/alecthomas/units v0.0.0-20240927000941-0f3dac36c52b/go.mod"
	"github.com/beorn7/perks v1.0.1"
	"github.com/beorn7/perks v1.0.1/go.mod"
	"github.com/cespare/xxhash/v2 v2.3.0"
	"github.com/cespare/xxhash/v2 v2.3.0/go.mod"
	"github.com/coreos/go-systemd/v22 v22.7.0"
	"github.com/coreos/go-systemd/v22 v22.7.0/go.mod"
	"github.com/davecgh/go-spew v1.1.0/go.mod"
	"github.com/davecgh/go-spew v1.1.1/go.mod"
	"github.com/google/go-cmp v0.7.0"
	"github.com/google/go-cmp v0.7.0/go.mod"
	"github.com/klauspost/compress v1.20.1"
	"github.com/klauspost/compress v1.20.1/go.mod"
	"github.com/kylelemons/godebug v1.1.0"
	"github.com/kylelemons/godebug v1.1.0/go.mod"
	"github.com/mdlayher/socket v0.8.0"
	"github.com/mdlayher/socket v0.8.0/go.mod"
	"github.com/mdlayher/vsock v1.4.0"
	"github.com/mdlayher/vsock v1.4.0/go.mod"
	"github.com/munnerz/goautoneg v0.0.0-20191010083416-a7dc8b61c822"
	"github.com/munnerz/goautoneg v0.0.0-20191010083416-a7dc8b61c822/go.mod"
	"github.com/nginx/nginx-plus-go-client/v3 v3.0.2"
	"github.com/nginx/nginx-plus-go-client/v3 v3.0.2/go.mod"
	"github.com/pandatix/go-abnf v0.5.5"
	"github.com/pandatix/go-abnf v0.5.5/go.mod"
	"github.com/pires/go-proxyproto v0.16.0"
	"github.com/pires/go-proxyproto v0.16.0/go.mod"
	"github.com/pmezard/go-difflib v1.0.0/go.mod"
	"github.com/prometheus/client_golang v1.25.0"
	"github.com/prometheus/client_golang v1.25.0/go.mod"
	"github.com/prometheus/client_model v0.6.3"
	"github.com/prometheus/client_model v0.6.3/go.mod"
	"github.com/prometheus/common v0.74.0"
	"github.com/prometheus/common v0.74.0/go.mod"
	"github.com/prometheus/exporter-toolkit v0.21.0"
	"github.com/prometheus/exporter-toolkit v0.21.0/go.mod"
	"github.com/prometheus/procfs v0.22.0"
	"github.com/prometheus/procfs v0.22.0/go.mod"
	"github.com/stretchr/objx v0.1.0/go.mod"
	"github.com/stretchr/objx v0.4.0/go.mod"
	"github.com/stretchr/objx v0.5.0/go.mod"
	"github.com/stretchr/objx v0.5.2/go.mod"
	"github.com/stretchr/testify v1.7.1/go.mod"
	"github.com/stretchr/testify v1.8.0/go.mod"
	"github.com/stretchr/testify v1.8.4/go.mod"
	"github.com/stretchr/testify v1.9.0/go.mod"
	"github.com/stretchr/testify v1.12.1"
	"github.com/stretchr/testify v1.12.1/go.mod"
	"github.com/xhit/go-str2duration/v2 v2.1.0"
	"github.com/xhit/go-str2duration/v2 v2.1.0/go.mod"
	"go.uber.org/goleak v1.3.0"
	"go.uber.org/goleak v1.3.0/go.mod"
	"go.yaml.in/yaml/v2 v2.4.5"
	"go.yaml.in/yaml/v2 v2.4.5/go.mod"
	"go.yaml.in/yaml/v3 v3.0.5"
	"go.yaml.in/yaml/v3 v3.0.5/go.mod"
	"golang.org/x/crypto v0.59.0"
	"golang.org/x/crypto v0.59.0/go.mod"
	"golang.org/x/net v0.62.0"
	"golang.org/x/net v0.62.0/go.mod"
	"golang.org/x/sync v0.25.0"
	"golang.org/x/sync v0.25.0/go.mod"
	"golang.org/x/sys v0.50.0"
	"golang.org/x/sys v0.50.0/go.mod"
	"golang.org/x/time v0.16.0"
	"golang.org/x/time v0.16.0/go.mod"
	"google.golang.org/protobuf v1.36.12"
	"google.golang.org/protobuf v1.36.12/go.mod"
	"gopkg.in/check.v1 v0.0.0-20161208181325-20d25e280405/go.mod"
	"gopkg.in/yaml.v3 v3.0.0-20200313102051-9f266ea9e77c/go.mod"
	"gopkg.in/yaml.v3 v3.0.1/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/nginx/nginx-prometheus-exporter/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"
S="${WORKDIR}/nginx-prometheus-exporter-${PV}"

LICENSE="Apache-2.0"
# Dependent module licenses
LICENSE+=" BSD MIT"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.26.9
"

src_compile() {
	mkdir -p "${S}"/bin || die
	ego build -o "${S}"/bin/${PN} .
}

src_install() {
	dobin bin/*
	einstalldocs
}
