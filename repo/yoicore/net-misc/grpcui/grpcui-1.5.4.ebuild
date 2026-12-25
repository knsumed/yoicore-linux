# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Web interface to call gRPC servers"
HOMEPAGE="https://github.com/fullstorydev/grpcui"

EGO_SUM=(
	"cel.dev/expr v0.25.2"
	"cel.dev/expr v0.25.2/go.mod"
	"cloud.google.com/go/auth v0.18.2"
	"cloud.google.com/go/auth v0.18.2/go.mod"
	"cloud.google.com/go/compute/metadata v0.9.0"
	"cloud.google.com/go/compute/metadata v0.9.0/go.mod"
	"github.com/bufbuild/protocompile v0.14.1"
	"github.com/bufbuild/protocompile v0.14.1/go.mod"
	"github.com/cespare/xxhash/v2 v2.3.0"
	"github.com/cespare/xxhash/v2 v2.3.0/go.mod"
	"github.com/cncf/xds/go v0.0.0-20260202195803-dba9d589def2"
	"github.com/cncf/xds/go v0.0.0-20260202195803-dba9d589def2/go.mod"
	"github.com/davecgh/go-spew v1.1.1"
	"github.com/davecgh/go-spew v1.1.1/go.mod"
	"github.com/envoyproxy/go-control-plane v0.14.0"
	"github.com/envoyproxy/go-control-plane v0.14.0/go.mod"
	"github.com/envoyproxy/go-control-plane/envoy v1.39.0"
	"github.com/envoyproxy/go-control-plane/envoy v1.39.0/go.mod"
	"github.com/envoyproxy/go-control-plane/ratelimit v0.1.0"
	"github.com/envoyproxy/go-control-plane/ratelimit v0.1.0/go.mod"
	"github.com/envoyproxy/protoc-gen-validate v1.3.3"
	"github.com/envoyproxy/protoc-gen-validate v1.3.3/go.mod"
	"github.com/felixge/httpsnoop v1.0.4"
	"github.com/felixge/httpsnoop v1.0.4/go.mod"
	"github.com/fullstorydev/grpcurl v1.9.3"
	"github.com/fullstorydev/grpcurl v1.9.3/go.mod"
	"github.com/go-jose/go-jose/v4 v4.1.4"
	"github.com/go-jose/go-jose/v4 v4.1.4/go.mod"
	"github.com/go-logr/logr v1.2.2/go.mod"
	"github.com/go-logr/logr v1.4.3"
	"github.com/go-logr/logr v1.4.3/go.mod"
	"github.com/go-logr/stdr v1.2.2"
	"github.com/go-logr/stdr v1.2.2/go.mod"
	"github.com/golang/protobuf v1.5.4"
	"github.com/golang/protobuf v1.5.4/go.mod"
	"github.com/google/go-cmp v0.7.0"
	"github.com/google/go-cmp v0.7.0/go.mod"
	"github.com/google/s2a-go v0.1.9"
	"github.com/google/s2a-go v0.1.9/go.mod"
	"github.com/google/uuid v1.6.0"
	"github.com/google/uuid v1.6.0/go.mod"
	"github.com/googleapis/enterprise-certificate-proxy v0.3.11"
	"github.com/googleapis/enterprise-certificate-proxy v0.3.11/go.mod"
	"github.com/googleapis/gax-go/v2 v2.17.0"
	"github.com/googleapis/gax-go/v2 v2.17.0/go.mod"
	"github.com/jhump/protoreflect v1.18.1"
	"github.com/jhump/protoreflect v1.18.1/go.mod"
	"github.com/jhump/protoreflect/v2 v2.0.0-beta.2"
	"github.com/jhump/protoreflect/v2 v2.0.0-beta.2/go.mod"
	"github.com/petermattis/goid v0.0.0-20260820044319-269ab09b5261"
	"github.com/petermattis/goid v0.0.0-20260820044319-269ab09b5261/go.mod"
	"github.com/pkg/browser v0.0.0-20240102092130-5ac0b6a4141c"
	"github.com/pkg/browser v0.0.0-20240102092130-5ac0b6a4141c/go.mod"
	"github.com/planetscale/vtprotobuf v0.6.1-0.20240319094008-0393e58bdf10"
	"github.com/planetscale/vtprotobuf v0.6.1-0.20240319094008-0393e58bdf10/go.mod"
	"github.com/pmezard/go-difflib v1.0.0"
	"github.com/pmezard/go-difflib v1.0.0/go.mod"
	"github.com/spiffe/go-spiffe/v2 v2.8.1"
	"github.com/spiffe/go-spiffe/v2 v2.8.1/go.mod"
	"github.com/stretchr/testify v1.11.1"
	"github.com/stretchr/testify v1.11.1/go.mod"
	"go.opentelemetry.io/auto/sdk v1.2.1"
	"go.opentelemetry.io/auto/sdk v1.2.1/go.mod"
	"go.opentelemetry.io/contrib/instrumentation/net/http/otelhttp v0.61.0"
	"go.opentelemetry.io/contrib/instrumentation/net/http/otelhttp v0.61.0/go.mod"
	"go.opentelemetry.io/otel v1.44.0"
	"go.opentelemetry.io/otel v1.44.0/go.mod"
	"go.opentelemetry.io/otel/metric v1.44.0"
	"go.opentelemetry.io/otel/metric v1.44.0/go.mod"
	"go.opentelemetry.io/otel/sdk v1.44.0"
	"go.opentelemetry.io/otel/sdk v1.44.0/go.mod"
	"go.opentelemetry.io/otel/sdk/metric v1.44.0"
	"go.opentelemetry.io/otel/sdk/metric v1.44.0/go.mod"
	"go.opentelemetry.io/otel/trace v1.44.0"
	"go.opentelemetry.io/otel/trace v1.44.0/go.mod"
	"golang.org/x/crypto v0.55.0"
	"golang.org/x/crypto v0.55.0/go.mod"
	"golang.org/x/net v0.58.0"
	"golang.org/x/net v0.58.0/go.mod"
	"golang.org/x/oauth2 v0.36.0"
	"golang.org/x/oauth2 v0.36.0/go.mod"
	"golang.org/x/sync v0.22.0"
	"golang.org/x/sync v0.22.0/go.mod"
	"golang.org/x/sys v0.1.0/go.mod"
	"golang.org/x/sys v0.47.0"
	"golang.org/x/sys v0.47.0/go.mod"
	"golang.org/x/term v0.45.0"
	"golang.org/x/term v0.45.0/go.mod"
	"golang.org/x/text v0.41.0"
	"golang.org/x/text v0.41.0/go.mod"
	"gonum.org/v1/gonum v0.17.0"
	"gonum.org/v1/gonum v0.17.0/go.mod"
	"google.golang.org/genproto/googleapis/api v0.0.0-20260526163538-3dc84a4a5aaa"
	"google.golang.org/genproto/googleapis/api v0.0.0-20260526163538-3dc84a4a5aaa/go.mod"
	"google.golang.org/genproto/googleapis/rpc v0.0.0-20260825221802-da73d73af1c5"
	"google.golang.org/genproto/googleapis/rpc v0.0.0-20260825221802-da73d73af1c5/go.mod"
	"google.golang.org/grpc v1.83.2"
	"google.golang.org/grpc v1.83.2/go.mod"
	"google.golang.org/protobuf v1.36.12"
	"google.golang.org/protobuf v1.36.12/go.mod"
	"gopkg.in/yaml.v3 v3.0.1"
	"gopkg.in/yaml.v3 v3.0.1/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/fullstorydev/grpcui/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="MIT"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD BSD-2 ISC"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.25.0
"

src_compile() {
	ego build -o bin/grpcui ./cmd/grpcui
}

src_install() {
	dobin bin/*
	einstalldocs
}
