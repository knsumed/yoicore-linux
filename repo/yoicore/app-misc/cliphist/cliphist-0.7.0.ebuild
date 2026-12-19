# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Wayland clipboard manager (history stored with bbolt)"
HOMEPAGE="https://github.com/sentriz/cliphist"

EGO_SUM=(
	"github.com/davecgh/go-spew v1.1.1"
	"github.com/pmezard/go-difflib v1.0.0"
	"github.com/rivo/uniseg v0.4.7"
	"github.com/rivo/uniseg v0.4.7/go.mod"
	"github.com/rogpeppe/go-internal v1.12.0"
	"github.com/rogpeppe/go-internal v1.12.0/go.mod"
	"github.com/stretchr/testify v1.8.1"
	"go.etcd.io/bbolt v1.3.9"
	"go.etcd.io/bbolt v1.3.9/go.mod"
	"go.senan.xyz/flagconf v0.1.9"
	"go.senan.xyz/flagconf v0.1.9/go.mod"
	"golang.org/x/image v0.21.0"
	"golang.org/x/image v0.21.0/go.mod"
	"golang.org/x/sync v0.8.0"
	"golang.org/x/sys v0.26.0"
	"golang.org/x/sys v0.26.0/go.mod"
	"golang.org/x/tools v0.24.0"
	"golang.org/x/tools v0.24.0/go.mod"
	"gopkg.in/yaml.v3 v3.0.1"
)
go-module_set_globals

SRC_URI="
	https://github.com/sentriz/cliphist/archive/v${PV}.tar.gz -> ${P}.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="GPL-3"
# Dependent module licenses
LICENSE+=" BSD MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="gui-apps/wl-clipboard"
BDEPEND=">=dev-lang/go-1.20"

src_compile() {
	ego build -o ${PN} .
}

src_install() {
	dobin ${PN}
	einstalldocs
}
