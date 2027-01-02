# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module toolchain-funcs

DESCRIPTION="Packet, where are you? -- eBPF-based Linux kernel networking debugger"
HOMEPAGE="https://github.com/cilium/pwru"

EGO_SUM=(
	"github.com/Asphaltt/mybtf v0.0.0-20250708022622-be6f548674b2"
	"github.com/Asphaltt/mybtf v0.0.0-20250708022622-be6f548674b2/go.mod"
	"github.com/BurntSushi/toml v0.3.1/go.mod"
	"github.com/BurntSushi/toml v1.6.0"
	"github.com/BurntSushi/toml v1.6.0/go.mod"
	"github.com/VividCortex/ewma v1.2.0"
	"github.com/VividCortex/ewma v1.2.0/go.mod"
	"github.com/cheggaaa/pb/v3 v3.1.7"
	"github.com/cheggaaa/pb/v3 v3.1.7/go.mod"
	"github.com/cilium/ebpf v0.22.0"
	"github.com/cilium/ebpf v0.22.0/go.mod"
	"github.com/cilium/lumberjack/v2 v2.4.2"
	"github.com/cilium/lumberjack/v2 v2.4.2/go.mod"
	"github.com/cloudflare/cbpfc v0.0.0-20260219140841-0661ad29132c"
	"github.com/cloudflare/cbpfc v0.0.0-20260219140841-0661ad29132c/go.mod"
	"github.com/fatih/color v1.18.0"
	"github.com/fatih/color v1.18.0/go.mod"
	"github.com/go-quicktest/qt v1.101.1-0.20240301121107-c6c8733fa1e6"
	"github.com/go-quicktest/qt v1.101.1-0.20240301121107-c6c8733fa1e6/go.mod"
	"github.com/google/go-cmp v0.7.0"
	"github.com/google/go-cmp v0.7.0/go.mod"
	"github.com/jsimonetti/rtnetlink/v2 v2.2.0"
	"github.com/jsimonetti/rtnetlink/v2 v2.2.0/go.mod"
	"github.com/kr/pretty v0.3.1"
	"github.com/kr/pretty v0.3.1/go.mod"
	"github.com/kr/text v0.2.0"
	"github.com/kr/text v0.2.0/go.mod"
	"github.com/leonhwangprojects/bice v0.1.3"
	"github.com/leonhwangprojects/bice v0.1.3/go.mod"
	"github.com/mattn/go-colorable v0.1.14"
	"github.com/mattn/go-colorable v0.1.14/go.mod"
	"github.com/mattn/go-isatty v0.0.20"
	"github.com/mattn/go-isatty v0.0.20/go.mod"
	"github.com/mattn/go-runewidth v0.0.16"
	"github.com/mattn/go-runewidth v0.0.16/go.mod"
	"github.com/mdlayher/netlink v1.8.0"
	"github.com/mdlayher/netlink v1.8.0/go.mod"
	"github.com/mdlayher/socket v0.5.1"
	"github.com/mdlayher/socket v0.5.1/go.mod"
	"github.com/pkg/errors v0.9.1"
	"github.com/pkg/errors v0.9.1/go.mod"
	"github.com/rivo/uniseg v0.2.0/go.mod"
	"github.com/rivo/uniseg v0.4.7"
	"github.com/rivo/uniseg v0.4.7/go.mod"
	"github.com/rogpeppe/go-internal v1.14.1"
	"github.com/rogpeppe/go-internal v1.14.1/go.mod"
	"github.com/spf13/pflag v1.0.10"
	"github.com/spf13/pflag v1.0.10/go.mod"
	"github.com/tklauser/ps v0.0.4"
	"github.com/tklauser/ps v0.0.4/go.mod"
	"github.com/vishvananda/netns v0.0.5"
	"github.com/vishvananda/netns v0.0.5/go.mod"
	"golang.org/x/arch v0.29.0"
	"golang.org/x/arch v0.29.0/go.mod"
	"golang.org/x/net v0.57.0"
	"golang.org/x/net v0.57.0/go.mod"
	"golang.org/x/sync v0.22.0"
	"golang.org/x/sync v0.22.0/go.mod"
	"golang.org/x/sys v0.6.0/go.mod"
	"golang.org/x/sys v0.47.0"
	"golang.org/x/sys v0.47.0/go.mod"
	"gopkg.in/check.v1 v0.0.0-20161208181325-20d25e280405/go.mod"
	"gopkg.in/yaml.v2 v2.2.2"
	"gopkg.in/yaml.v2 v2.2.2/go.mod"
	"rsc.io/c2go v0.0.0-20170620140410-520c22818a08"
	"rsc.io/c2go v0.0.0-20170620140410-520c22818a08/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/cilium/pwru/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="GPL-2"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD BSD-2 MIT"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	app-alternatives/lex
	app-alternatives/yacc
	llvm-core/clang[llvm_targets_BPF]
	>=dev-lang/go-1.25.0
"

src_compile() {
	# linked statically, from the bundled copy, as upstream does
	pushd libpcap >/dev/null || die
	econf --disable-{protochain,rdma,shared,usb,netmap,bluetooth,dbus} --without-{libnl,dpdk}
	emake CC="$(tc-getCC)"
	popd >/dev/null || die
	TARGET_GOARCH=amd64 ego generate

	mkdir "${T}"/bin || die
	ego build -o "${T}"/bin/${PN} .
}

src_install() {
	dobin "${T}"/bin/*
	einstalldocs
}
