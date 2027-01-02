# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="ssh-agent for TPMs"
HOMEPAGE="https://github.com/Foxboron/ssh-tpm-agent"

EGO_SUM=(
	"github.com/foxboron/go-tpm-keyfiles v0.0.0-20260427185012-515ba073c4c1"
	"github.com/foxboron/go-tpm-keyfiles v0.0.0-20260427185012-515ba073c4c1/go.mod"
	"github.com/google/go-configfs-tsm v0.2.2/go.mod"
	"github.com/google/go-tpm v0.9.7/go.mod"
	"github.com/google/go-tpm v0.9.9-0.20260124013517-8f8f42cba0de"
	"github.com/google/go-tpm v0.9.9-0.20260124013517-8f8f42cba0de/go.mod"
	"github.com/google/logger v1.1.1"
	"github.com/google/logger v1.1.1/go.mod"
	"github.com/google/uuid v1.3.1/go.mod"
	"github.com/google/uuid v1.6.0"
	"github.com/rogpeppe/go-internal v1.13.1"
	"github.com/rogpeppe/go-internal v1.13.1/go.mod"
	"go.uber.org/multierr v1.11.0"
	"go.uber.org/multierr v1.11.0/go.mod"
	"golang.org/x/crypto v0.50.0"
	"golang.org/x/crypto v0.50.0/go.mod"
	"golang.org/x/sys v0.43.0"
	"golang.org/x/sys v0.43.0/go.mod"
	"golang.org/x/term v0.42.0"
	"golang.org/x/term v0.42.0/go.mod"
	"golang.org/x/text v0.36.0"
	"golang.org/x/text v0.36.0/go.mod"
	"golang.org/x/tools v0.43.0"
	"golang.org/x/tools v0.43.0/go.mod"
	"kernel.org/pub/linux/libs/security/libcap/psx v1.2.70/go.mod"
	"github.com/awnumar/memcall v0.5.0"
	"github.com/awnumar/memcall v0.5.0/go.mod"
	"github.com/google/go-configfs-tsm v0.3.3-0.20240919001351-b4b5b84fdcbc"
	"github.com/google/go-configfs-tsm v0.3.3-0.20240919001351-b4b5b84fdcbc/go.mod"
	"github.com/google/go-sev-guest v0.14.0"
	"github.com/google/go-sev-guest v0.14.0/go.mod"
	"github.com/google/go-tdx-guest v0.3.2-0.20250814004405-ffb0869e6f4d"
	"github.com/google/go-tdx-guest v0.3.2-0.20250814004405-ffb0869e6f4d/go.mod"
	"github.com/google/go-tpm-tools v0.4.8"
	"github.com/google/go-tpm-tools v0.4.8/go.mod"
	"github.com/google/uuid v1.6.0/go.mod"
	"github.com/landlock-lsm/go-landlock v0.8.1"
	"github.com/landlock-lsm/go-landlock v0.8.1/go.mod"
	"google.golang.org/protobuf v1.36.11"
	"google.golang.org/protobuf v1.36.11/go.mod"
	"kernel.org/pub/linux/libs/security/libcap/psx v1.2.78"
	"kernel.org/pub/linux/libs/security/libcap/psx v1.2.78/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/Foxboron/ssh-tpm-agent/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="MIT"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD BSD-2 GPL-2"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.25.0
"

src_compile() {
	mkdir "${T}"/bin || die
	ego build -o "${T}"/bin/ ./cmd/...
}

src_install() {
	dobin "${T}"/bin/*
	einstalldocs
}
