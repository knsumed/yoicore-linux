# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Videoconference server that is easy to deploy"
HOMEPAGE="https://github.com/jech/galene"

EGO_SUM=(
	"github.com/at-wat/ebml-go v0.19.4"
	"github.com/at-wat/ebml-go v0.19.4/go.mod"
	"github.com/golang-jwt/jwt/v5 v5.3.1"
	"github.com/golang-jwt/jwt/v5 v5.3.1/go.mod"
	"github.com/google/uuid v1.6.0"
	"github.com/google/uuid v1.6.0/go.mod"
	"github.com/gorilla/websocket v1.5.3"
	"github.com/gorilla/websocket v1.5.3/go.mod"
	"github.com/jech/cert v0.0.0-20240301122532-f491cf43a77d"
	"github.com/jech/cert v0.0.0-20240301122532-f491cf43a77d/go.mod"
	"github.com/jech/samplebuilder v0.0.0-20241027120643-76c654ae55e1"
	"github.com/jech/samplebuilder v0.0.0-20241027120643-76c654ae55e1/go.mod"
	"github.com/pion/datachannel v1.6.3"
	"github.com/pion/datachannel v1.6.3/go.mod"
	"github.com/pion/dtls/v3 v3.1.15"
	"github.com/pion/dtls/v3 v3.1.15/go.mod"
	"github.com/pion/ice/v4 v4.4.8"
	"github.com/pion/ice/v4 v4.4.8/go.mod"
	"github.com/pion/interceptor v0.1.51"
	"github.com/pion/interceptor v0.1.51/go.mod"
	"github.com/pion/logging v0.2.4"
	"github.com/pion/logging v0.2.4/go.mod"
	"github.com/pion/mdns/v2 v2.2.2"
	"github.com/pion/mdns/v2 v2.2.2/go.mod"
	"github.com/pion/randutil v0.1.0"
	"github.com/pion/randutil v0.1.0/go.mod"
	"github.com/pion/rtcp v1.2.20"
	"github.com/pion/rtcp v1.2.20/go.mod"
	"github.com/pion/rtp v1.10.6"
	"github.com/pion/rtp v1.10.6/go.mod"
	"github.com/pion/sctp v1.12.0"
	"github.com/pion/sctp v1.12.0/go.mod"
	"github.com/pion/sdp/v3 v3.0.20"
	"github.com/pion/sdp/v3 v3.0.20/go.mod"
	"github.com/pion/srtp/v3 v3.1.3"
	"github.com/pion/srtp/v3 v3.1.3/go.mod"
	"github.com/pion/stun/v4 v4.0.1"
	"github.com/pion/stun/v4 v4.0.1/go.mod"
	"github.com/pion/transport/v5 v5.1.4"
	"github.com/pion/transport/v5 v5.1.4/go.mod"
	"github.com/pion/turn/v5 v5.1.3"
	"github.com/pion/turn/v5 v5.1.3/go.mod"
	"github.com/pion/webrtc/v4 v4.2.26"
	"github.com/pion/webrtc/v4 v4.2.26/go.mod"
	"github.com/stretchr/testify v1.12.1"
	"github.com/stretchr/testify v1.12.1/go.mod"
	"github.com/wlynxg/anet v0.0.5"
	"github.com/wlynxg/anet v0.0.5/go.mod"
	"go.yaml.in/yaml/v3 v3.0.5"
	"go.yaml.in/yaml/v3 v3.0.5/go.mod"
	"golang.org/x/crypto v0.48.0"
	"golang.org/x/crypto v0.48.0/go.mod"
	"golang.org/x/net v0.50.0"
	"golang.org/x/net v0.50.0/go.mod"
	"golang.org/x/sys v0.41.0"
	"golang.org/x/sys v0.41.0/go.mod"
	"golang.org/x/term v0.40.0"
	"golang.org/x/term v0.40.0/go.mod"
	"golang.org/x/time v0.14.0"
	"golang.org/x/time v0.14.0/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/jech/galene/archive/refs/tags/galene-${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"
S="${WORKDIR}/galene-galene-${PV}"

LICENSE="MIT"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD BSD-2"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.24.0
"

src_compile() {
	ego build -o galene
}

src_install() {
	dobin galene
	insinto /usr/share/galene
	doins -r static
	einstalldocs
}
