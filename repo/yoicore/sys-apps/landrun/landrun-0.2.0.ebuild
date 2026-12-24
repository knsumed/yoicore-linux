# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Run a program in a Landlock sandbox"
HOMEPAGE="https://github.com/Zouuup/landrun"

EGO_SUM=(
	"github.com/landlock-lsm/go-landlock v0.11.2"
	"github.com/landlock-lsm/go-landlock v0.11.2/go.mod"
	"github.com/stretchr/testify v1.12.1"
	"github.com/stretchr/testify v1.12.1/go.mod"
	"github.com/urfave/cli/v3 v3.14.0"
	"github.com/urfave/cli/v3 v3.14.0/go.mod"
	"go.yaml.in/yaml/v3 v3.0.5"
	"go.yaml.in/yaml/v3 v3.0.5/go.mod"
	"golang.org/x/sys v0.49.0"
	"golang.org/x/sys v0.49.0/go.mod"
	"kernel.org/pub/linux/libs/security/libcap/psx v1.2.78"
	"kernel.org/pub/linux/libs/security/libcap/psx v1.2.78/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/Zouuup/landrun/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="MIT"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD GPL-2"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.26.0
"

src_compile() {
	mkdir -p "${S}"/bin || die
	ego build -o "${S}"/bin/${PN} ./cmd/landrun
}

src_install() {
	dobin bin/*
	einstalldocs
}
