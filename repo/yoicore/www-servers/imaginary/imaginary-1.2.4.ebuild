# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Fast, simple, scalable HTTP microservice for high-level image processing"
HOMEPAGE="https://github.com/h2non/imaginary"

EGO_SUM=(
	"github.com/garyburd/redigo v1.6.0/go.mod"
	"github.com/h2non/bimg v1.1.2"
	"github.com/h2non/bimg v1.1.2/go.mod"
	"github.com/h2non/bimg v1.1.4"
	"github.com/h2non/bimg v1.1.4/go.mod"
	"github.com/h2non/filetype v1.1.0"
	"github.com/h2non/filetype v1.1.0/go.mod"
	"github.com/hashicorp/golang-lru v0.0.0-20160813221303-0a025b7e63ad"
	"github.com/hashicorp/golang-lru v0.0.0-20160813221303-0a025b7e63ad/go.mod"
	"github.com/rs/cors v0.0.0-20170727213201-7af7a1e09ba3"
	"github.com/rs/cors v0.0.0-20170727213201-7af7a1e09ba3/go.mod"
	"gopkg.in/throttled/throttled.v2 v2.0.3"
	"gopkg.in/throttled/throttled.v2 v2.0.3/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/h2non/imaginary/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="MIT"
# Dependent module licenses
LICENSE+=" BSD MPL-2.0"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	media-libs/vips
"
RDEPEND="${DEPEND}"
BDEPEND="
	>=dev-lang/go-1.12
	virtual/pkgconfig
"

src_prepare() {
	default
	# vips is built without its old interfaces; bimg's master has the same fix
	cd "${WORKDIR}"/go-mod/github.com/h2non/bimg@v1.1.4 || die
	chmod u+w . vips.h vips.go || die
	sed -i 's|vips/vips7compat.h|vips/vector.h|' vips.h || die
	sed -i 's/C.im__print_all/C.vips_object_print_all/' vips.go || die
}

src_compile() {
	mkdir -p "${S}"/bin || die
	ego build -o "${S}"/bin/${PN} .
}

src_install() {
	dobin bin/*
	einstalldocs
}
