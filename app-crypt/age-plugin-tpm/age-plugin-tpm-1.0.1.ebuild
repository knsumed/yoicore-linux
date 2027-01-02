# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="TPM plugin for age"
HOMEPAGE="https://github.com/Foxboron/age-plugin-tpm"

EGO_SUM=(
	"c2sp.org/CCTV/age v0.0.0-20251208015420-e9274a7bdbfd"
	"c2sp.org/CCTV/age v0.0.0-20251208015420-e9274a7bdbfd/go.mod"
	"filippo.io/age v1.3.0"
	"filippo.io/age v1.3.0/go.mod"
	"filippo.io/hpke v0.4.0"
	"filippo.io/hpke v0.4.0/go.mod"
	"filippo.io/nistec v0.0.4"
	"filippo.io/nistec v0.0.4/go.mod"
	"github.com/cpuguy83/go-md2man/v2 v2.0.6/go.mod"
	"github.com/google/go-configfs-tsm v0.3.3-0.20240919001351-b4b5b84fdcbc"
	"github.com/google/go-configfs-tsm v0.3.3-0.20240919001351-b4b5b84fdcbc/go.mod"
	"github.com/google/go-sev-guest v0.14.0"
	"github.com/google/go-sev-guest v0.14.0/go.mod"
	"github.com/google/go-tdx-guest v0.3.2-0.20241009005452-097ee70d0843"
	"github.com/google/go-tdx-guest v0.3.2-0.20241009005452-097ee70d0843/go.mod"
	"github.com/google/go-tpm v0.9.7"
	"github.com/google/go-tpm v0.9.7/go.mod"
	"github.com/google/go-tpm-tools v0.4.7"
	"github.com/google/go-tpm-tools v0.4.7/go.mod"
	"github.com/google/logger v1.1.1"
	"github.com/google/logger v1.1.1/go.mod"
	"github.com/google/uuid v1.6.0"
	"github.com/google/uuid v1.6.0/go.mod"
	"github.com/inconshreveable/mousetrap v1.1.0"
	"github.com/inconshreveable/mousetrap v1.1.0/go.mod"
	"github.com/rogpeppe/go-internal v1.14.1"
	"github.com/rogpeppe/go-internal v1.14.1/go.mod"
	"github.com/russross/blackfriday/v2 v2.1.0/go.mod"
	"github.com/spf13/cobra v1.10.2"
	"github.com/spf13/cobra v1.10.2/go.mod"
	"github.com/spf13/pflag v1.0.9/go.mod"
	"github.com/spf13/pflag v1.0.10"
	"github.com/spf13/pflag v1.0.10/go.mod"
	"go.uber.org/multierr v1.11.0"
	"go.uber.org/multierr v1.11.0/go.mod"
	"go.yaml.in/yaml/v3 v3.0.4/go.mod"
	"golang.org/x/crypto v0.46.0"
	"golang.org/x/crypto v0.46.0/go.mod"
	"golang.org/x/sys v0.39.0"
	"golang.org/x/sys v0.39.0/go.mod"
	"golang.org/x/term v0.38.0"
	"golang.org/x/term v0.38.0/go.mod"
	"golang.org/x/tools v0.39.0"
	"golang.org/x/tools v0.39.0/go.mod"
	"google.golang.org/protobuf v1.35.1"
	"google.golang.org/protobuf v1.35.1/go.mod"
	"gopkg.in/check.v1 v0.0.0-20161208181325-20d25e280405/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/Foxboron/age-plugin-tpm/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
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
	mkdir -p "${S}"/bin || die
	ego build -o "${S}"/bin/${PN} ./cmd/age-plugin-tpm
}

src_install() {
	dobin bin/*
	einstalldocs
}
