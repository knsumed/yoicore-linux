# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Interacting with remote container images and registries"
HOMEPAGE="https://github.com/google/go-containerregistry"

EGO_SUM=(
	"cloud.google.com/go/compute/metadata v0.7.0"
	"cloud.google.com/go/compute/metadata v0.7.0/go.mod"
	"github.com/Microsoft/go-winio v0.6.2"
	"github.com/Microsoft/go-winio v0.6.2/go.mod"
	"github.com/cespare/xxhash/v2 v2.3.0"
	"github.com/cespare/xxhash/v2 v2.3.0/go.mod"
	"github.com/containerd/errdefs v1.0.0"
	"github.com/containerd/errdefs v1.0.0/go.mod"
	"github.com/containerd/errdefs/pkg v0.3.0"
	"github.com/containerd/errdefs/pkg v0.3.0/go.mod"
	"github.com/cpuguy83/go-md2man/v2 v2.0.6/go.mod"
	"github.com/cpuguy83/go-md2man/v2 v2.0.7"
	"github.com/cpuguy83/go-md2man/v2 v2.0.7/go.mod"
	"github.com/davecgh/go-spew v1.1.1"
	"github.com/davecgh/go-spew v1.1.1/go.mod"
	"github.com/distribution/reference v0.6.0"
	"github.com/distribution/reference v0.6.0/go.mod"
	"github.com/docker/cli v29.7.2+incompatible"
	"github.com/docker/cli v29.7.2+incompatible/go.mod"
	"github.com/docker/docker-credential-helpers v0.9.3"
	"github.com/docker/docker-credential-helpers v0.9.3/go.mod"
	"github.com/docker/go-connections v0.7.0"
	"github.com/docker/go-connections v0.7.0/go.mod"
	"github.com/docker/go-units v0.5.0"
	"github.com/docker/go-units v0.5.0/go.mod"
	"github.com/felixge/httpsnoop v1.0.4"
	"github.com/felixge/httpsnoop v1.0.4/go.mod"
	"github.com/go-logr/logr v1.2.2/go.mod"
	"github.com/go-logr/logr v1.4.3"
	"github.com/go-logr/logr v1.4.3/go.mod"
	"github.com/go-logr/stdr v1.2.2"
	"github.com/go-logr/stdr v1.2.2/go.mod"
	"github.com/google/go-cmp v0.7.0"
	"github.com/google/go-cmp v0.7.0/go.mod"
	"github.com/google/uuid v1.6.0"
	"github.com/google/uuid v1.6.0/go.mod"
	"github.com/inconshreveable/mousetrap v1.1.0"
	"github.com/inconshreveable/mousetrap v1.1.0/go.mod"
	"github.com/klauspost/compress v1.19.2"
	"github.com/klauspost/compress v1.19.2/go.mod"
	"github.com/kr/pretty v0.3.1"
	"github.com/kr/pretty v0.3.1/go.mod"
	"github.com/kr/text v0.2.0"
	"github.com/kr/text v0.2.0/go.mod"
	"github.com/moby/docker-image-spec v1.3.1"
	"github.com/moby/docker-image-spec v1.3.1/go.mod"
	"github.com/moby/moby/api v1.55.0"
	"github.com/moby/moby/api v1.55.0/go.mod"
	"github.com/moby/moby/client v0.5.1"
	"github.com/moby/moby/client v0.5.1/go.mod"
	"github.com/opencontainers/go-digest v1.0.0"
	"github.com/opencontainers/go-digest v1.0.0/go.mod"
	"github.com/opencontainers/image-spec v1.1.1"
	"github.com/opencontainers/image-spec v1.1.1/go.mod"
	"github.com/pmezard/go-difflib v1.0.0"
	"github.com/pmezard/go-difflib v1.0.0/go.mod"
	"github.com/rogpeppe/go-internal v1.14.1"
	"github.com/rogpeppe/go-internal v1.14.1/go.mod"
	"github.com/russross/blackfriday/v2 v2.1.0"
	"github.com/russross/blackfriday/v2 v2.1.0/go.mod"
	"github.com/sirupsen/logrus v1.9.4"
	"github.com/sirupsen/logrus v1.9.4/go.mod"
	"github.com/spf13/cobra v1.10.2"
	"github.com/spf13/cobra v1.10.2/go.mod"
	"github.com/spf13/pflag v1.0.9/go.mod"
	"github.com/spf13/pflag v1.0.10"
	"github.com/spf13/pflag v1.0.10/go.mod"
	"github.com/stretchr/testify v1.11.1"
	"github.com/stretchr/testify v1.11.1/go.mod"
	"go.opentelemetry.io/auto/sdk v1.2.1"
	"go.opentelemetry.io/auto/sdk v1.2.1/go.mod"
	"go.opentelemetry.io/contrib/instrumentation/net/http/otelhttp v0.61.0"
	"go.opentelemetry.io/contrib/instrumentation/net/http/otelhttp v0.61.0/go.mod"
	"go.opentelemetry.io/otel v1.41.0"
	"go.opentelemetry.io/otel v1.41.0/go.mod"
	"go.opentelemetry.io/otel/metric v1.41.0"
	"go.opentelemetry.io/otel/metric v1.41.0/go.mod"
	"go.opentelemetry.io/otel/sdk v1.36.0"
	"go.opentelemetry.io/otel/sdk v1.36.0/go.mod"
	"go.opentelemetry.io/otel/sdk/metric v1.36.0"
	"go.opentelemetry.io/otel/sdk/metric v1.36.0/go.mod"
	"go.opentelemetry.io/otel/trace v1.41.0"
	"go.opentelemetry.io/otel/trace v1.41.0/go.mod"
	"go.yaml.in/yaml/v3 v3.0.4"
	"go.yaml.in/yaml/v3 v3.0.4/go.mod"
	"golang.org/x/mod v0.39.0"
	"golang.org/x/mod v0.39.0/go.mod"
	"golang.org/x/oauth2 v0.36.0"
	"golang.org/x/oauth2 v0.36.0/go.mod"
	"golang.org/x/sync v0.22.0"
	"golang.org/x/sync v0.22.0/go.mod"
	"golang.org/x/sys v0.47.0"
	"golang.org/x/sys v0.47.0/go.mod"
	"golang.org/x/tools v0.49.0"
	"golang.org/x/tools v0.49.0/go.mod"
	"gopkg.in/check.v1 v0.0.0-20161208181325-20d25e280405/go.mod"
	"gopkg.in/check.v1 v1.0.0-20201130134442-10cb98267c6c"
	"gopkg.in/check.v1 v1.0.0-20201130134442-10cb98267c6c/go.mod"
	"gopkg.in/yaml.v3 v3.0.1"
	"gopkg.in/yaml.v3 v3.0.1/go.mod"
	"gotest.tools/v3 v3.5.2"
	"gotest.tools/v3 v3.5.2/go.mod"
	"pgregory.net/rapid v1.2.0"
	"pgregory.net/rapid v1.2.0/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/google/go-containerregistry/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"
S="${WORKDIR}/go-containerregistry-${PV}"

LICENSE="Apache-2.0"
# Dependent module licenses
LICENSE+=" BSD BSD-2 ISC MIT MPL-2.0"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.25.0
"

src_compile() {
	mkdir "${T}"/bin || die
	ego build -o "${T}"/bin/ ./cmd/crane ./cmd/gcrane
}

src_install() {
	dobin "${T}"/bin/*
	einstalldocs
}
