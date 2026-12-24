# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="SSH agent that keeps its keys on a YubiKey"
HOMEPAGE="https://filippo.io/yubikey-agent"

EGO_SUM=(
	"github.com/twpayne/go-pinentry-minimal v0.0.0-20220113210447-2a5dc4396c2a"
	"github.com/twpayne/go-pinentry-minimal v0.0.0-20220113210447-2a5dc4396c2a/go.mod"
	"golang.org/x/crypto v0.62.0"
	"golang.org/x/crypto v0.62.0/go.mod"
	"golang.org/x/sys v0.51.0"
	"golang.org/x/sys v0.51.0/go.mod"
	"golang.org/x/term v0.49.0"
	"golang.org/x/term v0.49.0/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/FiloSottile/yubikey-agent/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="BSD"
# Dependent module licenses
LICENSE+=" MIT"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	sys-apps/pcsc-lite
"
RDEPEND="
	${DEPEND}
	app-crypt/pinentry
"
BDEPEND="
	>=dev-lang/go-1.27.0
	virtual/pkgconfig
"

src_compile() {
	mkdir -p "${S}"/bin || die
	ego build -o "${S}"/bin/${PN} .
}

src_install() {
	dobin bin/*
	einstalldocs
}
