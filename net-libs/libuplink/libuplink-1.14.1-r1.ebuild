# Copyright 1999-2025 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="C library for the Storj V3 network (libuplink)"
HOMEPAGE="https://www.storj.io/ https://github.com/storj/uplink-c"
MY_PN="uplink-c"

EGO_SUM=(
	"github.com/calebcase/tmpfile v1.0.3"
	"github.com/calebcase/tmpfile v1.0.3/go.mod"
	"github.com/flynn/noise v1.0.0"
	"github.com/flynn/noise v1.0.0/go.mod"
	"github.com/gogo/protobuf v1.3.2"
	"github.com/gogo/protobuf v1.3.2/go.mod"
	"github.com/jtolio/noiseconn v0.0.0-20230301220541-88105e6c8ac6"
	"github.com/jtolio/noiseconn v0.0.0-20230301220541-88105e6c8ac6/go.mod"
	"github.com/klauspost/compress v1.17.7"
	"github.com/klauspost/compress v1.17.7/go.mod"
	"github.com/klauspost/cpuid/v2 v2.2.5"
	"github.com/klauspost/cpuid/v2 v2.2.5/go.mod"
	"github.com/spacemonkeygo/monkit/v3 v3.0.25-0.20251022131615-eb24eb109368"
	"github.com/spacemonkeygo/monkit/v3 v3.0.25-0.20251022131615-eb24eb109368/go.mod"
	"github.com/zeebo/blake3 v0.2.3"
	"github.com/zeebo/blake3 v0.2.3/go.mod"
	"github.com/zeebo/errs v1.4.0"
	"github.com/zeebo/errs v1.4.0/go.mod"
	"golang.org/x/crypto v0.48.0"
	"golang.org/x/crypto v0.48.0/go.mod"
	"golang.org/x/sync v0.19.0"
	"golang.org/x/sync v0.19.0/go.mod"
	"golang.org/x/sys v0.41.1-0.20260303015103-eaaaaee1dc1a"
	"golang.org/x/sys v0.41.1-0.20260303015103-eaaaaee1dc1a/go.mod"
	"storj.io/common v0.0.0-20260424095045-b08642b6e25d"
	"storj.io/common v0.0.0-20260424095045-b08642b6e25d/go.mod"
	"storj.io/drpc v0.0.35-0.20250513201419-f7819ea69b55"
	"storj.io/drpc v0.0.35-0.20250513201419-f7819ea69b55/go.mod"
	"storj.io/eventkit v0.0.0-20250410172343-61f26d3de156"
	"storj.io/eventkit v0.0.0-20250410172343-61f26d3de156/go.mod"
	"storj.io/infectious v0.0.2"
	"storj.io/infectious v0.0.2/go.mod"
	"storj.io/picobuf v0.0.4"
	"storj.io/picobuf v0.0.4/go.mod"
	"storj.io/uplink v1.14.1"
	"storj.io/uplink v1.14.1/go.mod"
)
go-module_set_globals
SRC_URI="
https://github.com/storj/${MY_PN}/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz
${EGO_SUM_SRC_URI}
"

S="${WORKDIR}/${MY_PN}-${PV}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

IUSE="static-libs"

RESTRICT="test"

BDEPEND="
	>=dev-lang/go-1.25.0:=
	app-arch/unzip
	virtual/pkgconfig
"

src_prepare() {
	default

	# remove upstream's pre-stripped flags and add SONAME
	sed -i \
		-e 's/LDFLAGS="-s -w"/LDFLAGS="-extldflags=-Wl,-soname,libuplink.so"/' \
		scripts/build-lib || die
}

src_compile() {
	emake build
}

src_install() {
	# Shared libs
	dolib.so .build/libuplink.so

	# Optional static libs
	if use static-libs ; then
	dolib.a  .build/libuplink.a
	fi

	# Headers (upstream copies them into .build/uplink)
	insinto /usr/include/uplink
	doins .build/uplink/*.h

	# pkg-config file
	insinto /usr/$(get_libdir)/pkgconfig
	doins .build/libuplink.pc
}
