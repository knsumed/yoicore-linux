# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Template-free customization of Kubernetes YAML manifests"
HOMEPAGE="https://github.com/kubernetes-sigs/kustomize"

EGO_SUM=(
	"github.com/blang/semver/v4 v4.0.0"
	"github.com/blang/semver/v4 v4.0.0/go.mod"
	"github.com/cpuguy83/go-md2man/v2 v2.0.6/go.mod"
	"github.com/davecgh/go-spew v1.1.0/go.mod"
	"github.com/davecgh/go-spew v1.1.1/go.mod"
	"github.com/go-errors/errors v1.5.1"
	"github.com/go-errors/errors v1.5.1/go.mod"
	"github.com/go-openapi/jsonpointer v1.0.0"
	"github.com/go-openapi/jsonpointer v1.0.0/go.mod"
	"github.com/go-openapi/jsonreference v1.0.0"
	"github.com/go-openapi/jsonreference v1.0.0/go.mod"
	"github.com/go-openapi/testify/v2 v2.6.0"
	"github.com/go-openapi/testify/v2 v2.6.0/go.mod"
	"github.com/google/gnostic-models v0.7.1"
	"github.com/google/gnostic-models v0.7.1/go.mod"
	"github.com/google/go-cmp v0.7.0"
	"github.com/google/go-cmp v0.7.0/go.mod"
	"github.com/inconshreveable/mousetrap v1.1.0"
	"github.com/inconshreveable/mousetrap v1.1.0/go.mod"
	"github.com/kr/pretty v0.1.0/go.mod"
	"github.com/kr/pty v1.1.1/go.mod"
	"github.com/kr/text v0.1.0/go.mod"
	"github.com/monochromegane/go-gitignore v0.0.0-20200626010858-205db1a8cc00"
	"github.com/monochromegane/go-gitignore v0.0.0-20200626010858-205db1a8cc00/go.mod"
	"github.com/pmezard/go-difflib v1.0.0/go.mod"
	"github.com/russross/blackfriday/v2 v2.1.0/go.mod"
	"github.com/sergi/go-diff v1.4.0"
	"github.com/sergi/go-diff v1.4.0/go.mod"
	"github.com/spf13/cobra v1.10.2"
	"github.com/spf13/cobra v1.10.2/go.mod"
	"github.com/spf13/pflag v1.0.9/go.mod"
	"github.com/spf13/pflag v1.0.10"
	"github.com/spf13/pflag v1.0.10/go.mod"
	"github.com/stretchr/objx v0.1.0/go.mod"
	"github.com/stretchr/objx v0.5.3"
	"github.com/stretchr/objx v0.5.3/go.mod"
	"github.com/stretchr/testify v1.4.0/go.mod"
	"github.com/stretchr/testify v1.7.0/go.mod"
	"github.com/stretchr/testify v1.12.1"
	"github.com/stretchr/testify v1.12.1/go.mod"
	"github.com/xlab/treeprint v1.2.0"
	"github.com/xlab/treeprint v1.2.0/go.mod"
	"go.uber.org/goleak v1.3.0"
	"go.uber.org/goleak v1.3.0/go.mod"
	"go.yaml.in/yaml/v2 v2.4.4"
	"go.yaml.in/yaml/v2 v2.4.4/go.mod"
	"go.yaml.in/yaml/v3 v3.0.4/go.mod"
	"go.yaml.in/yaml/v3 v3.0.5"
	"go.yaml.in/yaml/v3 v3.0.5/go.mod"
	"golang.org/x/sys v0.48.0"
	"golang.org/x/sys v0.48.0/go.mod"
	"golang.org/x/text v0.42.0"
	"golang.org/x/text v0.42.0/go.mod"
	"google.golang.org/protobuf v1.36.12"
	"google.golang.org/protobuf v1.36.12/go.mod"
	"gopkg.in/check.v1 v0.0.0-20161208181325-20d25e280405/go.mod"
	"gopkg.in/check.v1 v1.0.0-20190902080502-41f04d3bba15/go.mod"
	"gopkg.in/evanphx/json-patch.v4 v4.13.0"
	"gopkg.in/evanphx/json-patch.v4 v4.13.0/go.mod"
	"gopkg.in/inf.v0 v0.9.1"
	"gopkg.in/inf.v0 v0.9.1/go.mod"
	"gopkg.in/yaml.v2 v2.2.2/go.mod"
	"gopkg.in/yaml.v2 v2.4.0/go.mod"
	"gopkg.in/yaml.v3 v3.0.0-20200313102051-9f266ea9e77c/go.mod"
	"k8s.io/kube-openapi v0.0.0-20261001230523-97fa35140926"
	"k8s.io/kube-openapi v0.0.0-20261001230523-97fa35140926/go.mod"
	"sigs.k8s.io/json v0.0.0-20250730193827-2d320260d730"
	"sigs.k8s.io/json v0.0.0-20250730193827-2d320260d730/go.mod"
	"sigs.k8s.io/kustomize/api v0.21.3"
	"sigs.k8s.io/kustomize/api v0.21.3/go.mod"
	"sigs.k8s.io/kustomize/cmd/config v0.21.3"
	"sigs.k8s.io/kustomize/cmd/config v0.21.3/go.mod"
	"sigs.k8s.io/kustomize/kyaml v0.21.3"
	"sigs.k8s.io/kustomize/kyaml v0.21.3/go.mod"
	"sigs.k8s.io/randfill v1.0.0"
	"sigs.k8s.io/randfill v1.0.0/go.mod"
	"sigs.k8s.io/yaml v1.6.0"
	"sigs.k8s.io/yaml v1.6.0/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/kubernetes-sigs/kustomize/archive/refs/tags/kustomize/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"
S="${WORKDIR}/kustomize-kustomize-v${PV}/kustomize"

LICENSE="Apache-2.0"
# Dependent module licenses
LICENSE+=" BSD MIT"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.27.0
"

src_compile() {
	# the released modules of go.mod, not the whole workspace of the repository
	export GOWORK=off
	mkdir "${T}"/bin || die
	ego build -o "${T}"/bin/${PN} .
}

src_install() {
	dobin "${T}"/bin/*
	einstalldocs
}
