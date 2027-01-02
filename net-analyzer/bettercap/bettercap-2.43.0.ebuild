# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Tool for network reconnaissance and attacks"
HOMEPAGE="https://github.com/bettercap/bettercap"

EGO_SUM=(
	"github.com/acarl005/stripansi v0.0.0-20180116102854-5a71ef0e047d"
	"github.com/acarl005/stripansi v0.0.0-20180116102854-5a71ef0e047d/go.mod"
	"github.com/adrianmo/go-nmea v1.10.0"
	"github.com/adrianmo/go-nmea v1.10.0/go.mod"
	"github.com/antchfx/jsonquery v1.3.6"
	"github.com/antchfx/jsonquery v1.3.6/go.mod"
	"github.com/antchfx/xpath v1.3.6"
	"github.com/antchfx/xpath v1.3.6/go.mod"
	"github.com/bettercap/nrf24 v0.0.0-20190219153547-aa37e6d0e0eb"
	"github.com/bettercap/nrf24 v0.0.0-20190219153547-aa37e6d0e0eb/go.mod"
	"github.com/bettercap/readline v0.0.0-20210228151553-655e48bcb7bf"
	"github.com/bettercap/readline v0.0.0-20210228151553-655e48bcb7bf/go.mod"
	"github.com/bettercap/recording v0.0.0-20190408083647-3ce1dcf032e3"
	"github.com/bettercap/recording v0.0.0-20190408083647-3ce1dcf032e3/go.mod"
	"github.com/cenkalti/backoff v2.2.1+incompatible"
	"github.com/cenkalti/backoff v2.2.1+incompatible/go.mod"
	"github.com/dustin/go-humanize v1.0.1"
	"github.com/dustin/go-humanize v1.0.1/go.mod"
	"github.com/elazarl/goproxy v1.7.2"
	"github.com/elazarl/goproxy v1.7.2/go.mod"
	"github.com/evilsocket/islazy v1.11.0"
	"github.com/evilsocket/islazy v1.11.0/go.mod"
	"github.com/florianl/go-nfqueue/v2 v2.0.0"
	"github.com/florianl/go-nfqueue/v2 v2.0.0/go.mod"
	"github.com/gobwas/glob v0.0.0-20181002190808-e7a84e9525fe"
	"github.com/gobwas/glob v0.0.0-20181002190808-e7a84e9525fe/go.mod"
	"github.com/godbus/dbus/v5 v5.1.0"
	"github.com/godbus/dbus/v5 v5.1.0/go.mod"
	"github.com/golang/groupcache v0.0.0-20241129210726-2c02b8208cf8"
	"github.com/golang/groupcache v0.0.0-20241129210726-2c02b8208cf8/go.mod"
	"github.com/google/go-github v17.0.0+incompatible"
	"github.com/google/go-github v17.0.0+incompatible/go.mod"
	"github.com/google/go-querystring v1.1.0"
	"github.com/google/go-querystring v1.1.0/go.mod"
	"github.com/google/gousb v1.1.3"
	"github.com/google/gousb v1.1.3/go.mod"
	"github.com/google/jsonschema-go v0.4.3"
	"github.com/google/jsonschema-go v0.4.3/go.mod"
	"github.com/gopacket/gopacket v1.7.2"
	"github.com/gopacket/gopacket v1.7.2/go.mod"
	"github.com/gorilla/mux v1.8.1"
	"github.com/gorilla/mux v1.8.1/go.mod"
	"github.com/gorilla/websocket v1.5.3"
	"github.com/gorilla/websocket v1.5.3/go.mod"
	"github.com/hashicorp/go-bexpr v0.1.14"
	"github.com/hashicorp/go-bexpr v0.1.14/go.mod"
	"github.com/inconshreveable/go-vhost v1.0.0"
	"github.com/inconshreveable/go-vhost v1.0.0/go.mod"
	"github.com/jpillora/go-tld v1.2.1"
	"github.com/jpillora/go-tld v1.2.1/go.mod"
	"github.com/kr/binarydist v0.1.0"
	"github.com/kr/binarydist v0.1.0/go.mod"
	"github.com/malfunkt/iprange v0.9.0"
	"github.com/malfunkt/iprange v0.9.0/go.mod"
	"github.com/mdlayher/dhcp6 v0.0.0-20190311162359-2a67805d7d0b"
	"github.com/mdlayher/dhcp6 v0.0.0-20190311162359-2a67805d7d0b/go.mod"
	"github.com/mdlayher/genetlink v1.4.0"
	"github.com/mdlayher/genetlink v1.4.0/go.mod"
	"github.com/mdlayher/netlink v1.9.0"
	"github.com/mdlayher/netlink v1.9.0/go.mod"
	"github.com/mdlayher/socket v0.6.0"
	"github.com/mdlayher/socket v0.6.0/go.mod"
	"github.com/miekg/dns v1.1.67"
	"github.com/miekg/dns v1.1.67/go.mod"
	"github.com/mitchellh/go-homedir v1.1.0"
	"github.com/mitchellh/go-homedir v1.1.0/go.mod"
	"github.com/mitchellh/mapstructure v1.5.0"
	"github.com/mitchellh/mapstructure v1.5.0/go.mod"
	"github.com/mitchellh/pointerstructure v1.2.1"
	"github.com/mitchellh/pointerstructure v1.2.1/go.mod"
	"github.com/modelcontextprotocol/go-sdk v1.8.0"
	"github.com/modelcontextprotocol/go-sdk v1.8.0/go.mod"
	"github.com/phin1x/go-ipp v1.6.1"
	"github.com/phin1x/go-ipp v1.6.1/go.mod"
	"github.com/pkg/errors v0.9.1"
	"github.com/pkg/errors v0.9.1/go.mod"
	"github.com/robertkrimen/otto v0.5.1"
	"github.com/robertkrimen/otto v0.5.1/go.mod"
	"github.com/segmentio/asm v1.1.3"
	"github.com/segmentio/asm v1.1.3/go.mod"
	"github.com/segmentio/encoding v0.5.4"
	"github.com/segmentio/encoding v0.5.4/go.mod"
	"github.com/tarm/serial v0.0.0-20180830185346-98f6abe2eb07"
	"github.com/tarm/serial v0.0.0-20180830185346-98f6abe2eb07/go.mod"
	"github.com/thoj/go-ircevent v0.0.0-20210723090443-73e444401d64"
	"github.com/thoj/go-ircevent v0.0.0-20210723090443-73e444401d64/go.mod"
	"github.com/yosida95/uritemplate/v3 v3.0.2"
	"github.com/yosida95/uritemplate/v3 v3.0.2/go.mod"
	"go.einride.tech/can v0.14.0"
	"go.einride.tech/can v0.14.0/go.mod"
	"golang.org/x/crypto v0.54.0"
	"golang.org/x/crypto v0.54.0/go.mod"
	"golang.org/x/net v0.57.0"
	"golang.org/x/net v0.57.0/go.mod"
	"golang.org/x/oauth2 v0.35.0"
	"golang.org/x/oauth2 v0.35.0/go.mod"
	"golang.org/x/sync v0.22.0"
	"golang.org/x/sync v0.22.0/go.mod"
	"golang.org/x/sys v0.47.0"
	"golang.org/x/sys v0.47.0/go.mod"
	"golang.org/x/text v0.40.0"
	"golang.org/x/text v0.40.0/go.mod"
	"golang.org/x/time v0.15.0"
	"golang.org/x/time v0.15.0/go.mod"
	"gopkg.in/sourcemap.v1 v1.0.5"
	"gopkg.in/sourcemap.v1 v1.0.5/go.mod"
	"gopkg.in/yaml.v3 v3.0.1"
	"gopkg.in/yaml.v3 v3.0.1/go.mod"
	"tinygo.org/x/bluetooth v0.17.1-0.20261130103223-e5654d5c5a4b"
	"tinygo.org/x/bluetooth v0.17.1-0.20261130103223-e5654d5c5a4b/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/bettercap/bettercap/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="GPL-3"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD BSD-2 ISC MIT MPL-2.0"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	net-libs/libnetfilter_queue
	net-libs/libpcap
	virtual/libusb:1
"
DEPEND="
	net-libs/libnetfilter_queue
	net-libs/libpcap
	virtual/libusb:1
"
BDEPEND="
	>=dev-lang/go-1.25.0
	virtual/pkgconfig
"

src_compile() {
	mkdir bin || die
	ego build -o bin/ .
}

src_install() {
	dobin bin/*
	einstalldocs
}
