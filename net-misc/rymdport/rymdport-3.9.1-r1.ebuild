# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop go-module xdg

DESCRIPTION="Encrypted file sharing between computers, compatible with Magic Wormhole"
HOMEPAGE="https://rymdport.github.io"

EGO_SUM=(
	"fyne.io/fyne/v2 v2.6.1"
	"fyne.io/fyne/v2 v2.6.1/go.mod"
	"fyne.io/systray v1.11.0"
	"fyne.io/systray v1.11.0/go.mod"
	"github.com/BurntSushi/toml v1.4.0"
	"github.com/BurntSushi/toml v1.4.0/go.mod"
	"github.com/alecthomas/assert/v2 v2.11.0"
	"github.com/alecthomas/assert/v2 v2.11.0/go.mod"
	"github.com/alecthomas/repr v0.4.0"
	"github.com/alecthomas/repr v0.4.0/go.mod"
	"github.com/coder/websocket v1.8.13"
	"github.com/coder/websocket v1.8.13/go.mod"
	"github.com/creack/pty v1.1.9/go.mod"
	"github.com/davecgh/go-spew v1.1.1"
	"github.com/davecgh/go-spew v1.1.1/go.mod"
	"github.com/felixge/fgprof v0.9.3"
	"github.com/felixge/fgprof v0.9.3/go.mod"
	"github.com/fredbi/uri v1.1.0"
	"github.com/fredbi/uri v1.1.0/go.mod"
	"github.com/fsnotify/fsnotify v1.7.0"
	"github.com/fsnotify/fsnotify v1.7.0/go.mod"
	"github.com/fyne-io/gl-js v0.1.0"
	"github.com/fyne-io/gl-js v0.1.0/go.mod"
	"github.com/fyne-io/glfw-js v0.2.0"
	"github.com/fyne-io/glfw-js v0.2.0/go.mod"
	"github.com/fyne-io/image v0.1.1"
	"github.com/fyne-io/image v0.1.1/go.mod"
	"github.com/fyne-io/oksvg v0.1.0"
	"github.com/fyne-io/oksvg v0.1.0/go.mod"
	"github.com/fynelabs/fyneselfupdate v0.1.2"
	"github.com/fynelabs/fyneselfupdate v0.1.2/go.mod"
	"github.com/fynelabs/selfupdate v0.2.1"
	"github.com/fynelabs/selfupdate v0.2.1/go.mod"
	"github.com/go-gl/gl v0.0.0-20231021071112-07e5d0ea2e71"
	"github.com/go-gl/gl v0.0.0-20231021071112-07e5d0ea2e71/go.mod"
	"github.com/go-gl/glfw/v3.3/glfw v0.0.0-20240506104042-037f3cc74f2a"
	"github.com/go-gl/glfw/v3.3/glfw v0.0.0-20240506104042-037f3cc74f2a/go.mod"
	"github.com/go-text/render v0.2.0"
	"github.com/go-text/render v0.2.0/go.mod"
	"github.com/go-text/typesetting v0.2.1"
	"github.com/go-text/typesetting v0.2.1/go.mod"
	"github.com/go-text/typesetting-utils v0.0.0-20241103174707-87a29e9e6066"
	"github.com/go-text/typesetting-utils v0.0.0-20241103174707-87a29e9e6066/go.mod"
	"github.com/godbus/dbus/v5 v5.1.0"
	"github.com/godbus/dbus/v5 v5.1.0/go.mod"
	"github.com/google/pprof v0.0.0-20211214055906-6f57359322fd"
	"github.com/google/pprof v0.0.0-20211214055906-6f57359322fd/go.mod"
	"github.com/gorilla/websocket v1.5.3"
	"github.com/gorilla/websocket v1.5.3/go.mod"
	"github.com/hack-pad/go-indexeddb v0.3.2"
	"github.com/hack-pad/go-indexeddb v0.3.2/go.mod"
	"github.com/hack-pad/safejs v0.1.0"
	"github.com/hack-pad/safejs v0.1.0/go.mod"
	"github.com/hexops/gotextdiff v1.0.3"
	"github.com/hexops/gotextdiff v1.0.3/go.mod"
	"github.com/jeandeaual/go-locale v0.0.0-20241217141322-fcc2cadd6f08"
	"github.com/jeandeaual/go-locale v0.0.0-20241217141322-fcc2cadd6f08/go.mod"
	"github.com/jsummers/gobmp v0.0.0-20230614200233-a9de23ed2e25"
	"github.com/jsummers/gobmp v0.0.0-20230614200233-a9de23ed2e25/go.mod"
	"github.com/klauspost/compress v1.18.0"
	"github.com/klauspost/compress v1.18.0/go.mod"
	"github.com/kr/text v0.2.0"
	"github.com/kr/text v0.2.0/go.mod"
	"github.com/nfnt/resize v0.0.0-20180221191011-83c6a9932646"
	"github.com/nfnt/resize v0.0.0-20180221191011-83c6a9932646/go.mod"
	"github.com/nicksnyder/go-i18n/v2 v2.5.1"
	"github.com/nicksnyder/go-i18n/v2 v2.5.1/go.mod"
	"github.com/niemeyer/pretty v0.0.0-20200227124842-a10e7caefd8e"
	"github.com/niemeyer/pretty v0.0.0-20200227124842-a10e7caefd8e/go.mod"
	"github.com/pkg/profile v1.7.0"
	"github.com/pkg/profile v1.7.0/go.mod"
	"github.com/pmezard/go-difflib v1.0.0"
	"github.com/pmezard/go-difflib v1.0.0/go.mod"
	"github.com/rymdport/go-qrcode v1.2.1"
	"github.com/rymdport/go-qrcode v1.2.1/go.mod"
	"github.com/rymdport/portal v0.4.2"
	"github.com/rymdport/portal v0.4.2/go.mod"
	"github.com/rymdport/wormhole v0.4.0"
	"github.com/rymdport/wormhole v0.4.0/go.mod"
	"github.com/srwiley/oksvg v0.0.0-20221011165216-be6e8873101c"
	"github.com/srwiley/oksvg v0.0.0-20221011165216-be6e8873101c/go.mod"
	"github.com/srwiley/rasterx v0.0.0-20220730225603-2ab79fcdd4ef"
	"github.com/srwiley/rasterx v0.0.0-20220730225603-2ab79fcdd4ef/go.mod"
	"github.com/stretchr/testify v1.10.0"
	"github.com/stretchr/testify v1.10.0/go.mod"
	"github.com/yuin/goldmark v1.7.12"
	"github.com/yuin/goldmark v1.7.12/go.mod"
	"golang.org/x/crypto v0.39.0"
	"golang.org/x/crypto v0.39.0/go.mod"
	"golang.org/x/image v0.24.0"
	"golang.org/x/image v0.24.0/go.mod"
	"golang.org/x/net v0.39.0"
	"golang.org/x/net v0.39.0/go.mod"
	"golang.org/x/sys v0.33.0"
	"golang.org/x/sys v0.33.0/go.mod"
	"golang.org/x/text v0.26.0"
	"golang.org/x/text v0.26.0/go.mod"
	"gopkg.in/check.v1 v0.0.0-20161208181325-20d25e280405/go.mod"
	"gopkg.in/check.v1 v1.0.0-20200227125254-8fa46927fb4f"
	"gopkg.in/check.v1 v1.0.0-20200227125254-8fa46927fb4f/go.mod"
	"gopkg.in/yaml.v3 v3.0.1"
	"gopkg.in/yaml.v3 v3.0.1/go.mod"
	"salsa.debian.org/vasudev/gospake2 v0.0.0-20210510093858-d91629950ad1"
	"salsa.debian.org/vasudev/gospake2 v0.0.0-20210510093858-d91629950ad1/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/Jacalz/rymdport/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="GPL-3+"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD BSD-2 GPL-3 ISC MIT Unlicense"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	media-libs/libglvnd[X]
	x11-libs/libX11
	x11-libs/libXcursor
	x11-libs/libXi
	x11-libs/libXinerama
	x11-libs/libXrandr
	x11-libs/libXxf86vm
"
RDEPEND="${DEPEND}"
BDEPEND="
	>=dev-lang/go-1.23.0
	virtual/pkgconfig
"

src_compile() {
	mkdir -p "${S}"/bin || die
	ego build -o "${S}"/bin/${PN} .
}

src_install() {
	dobin bin/*
	domenu internal/assets/unix/io.github.jacalz.rymdport.desktop
	newicon -s scalable internal/assets/svg/icon.svg io.github.jacalz.rymdport.svg
	einstalldocs
}
