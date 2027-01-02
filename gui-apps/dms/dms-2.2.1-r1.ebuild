# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop go-module shell-completion xdg

DESCRIPTION="Dank Material Shell: panel, launcher, dock and settings for Wayland compositors"
HOMEPAGE="https://github.com/duxlabs-dev/dux-shell"

COMMON_COMMIT=e34fbea8972dfa64049ffc4cfd009d94cde0ee9e

EGO_SUM=(
	"github.com/Microsoft/go-winio v0.6.4"
	"github.com/Microsoft/go-winio v0.6.4/go.mod"
	"github.com/ProtonMail/go-crypto v1.5.2"
	"github.com/ProtonMail/go-crypto v1.5.2/go.mod"
	"github.com/Wifx/gonetworkmanager/v2 v2.2.0"
	"github.com/Wifx/gonetworkmanager/v2 v2.2.0/go.mod"
	"github.com/alecthomas/assert/v2 v2.11.0"
	"github.com/alecthomas/assert/v2 v2.11.0/go.mod"
	"github.com/alecthomas/chroma/v2 v2.27.0"
	"github.com/alecthomas/chroma/v2 v2.27.0/go.mod"
	"github.com/alecthomas/repr v0.5.2"
	"github.com/alecthomas/repr v0.5.2/go.mod"
	"github.com/anmitsu/go-shlex v0.0.0-20200514113438-38f4b401e2be"
	"github.com/anmitsu/go-shlex v0.0.0-20200514113438-38f4b401e2be/go.mod"
	"github.com/armon/go-socks5 v0.0.0-20160902184237-e75332964ef5"
	"github.com/armon/go-socks5 v0.0.0-20160902184237-e75332964ef5/go.mod"
	"github.com/atotto/clipboard v0.1.4"
	"github.com/atotto/clipboard v0.1.4/go.mod"
	"github.com/aymanbagabas/go-osc52/v2 v2.0.1"
	"github.com/aymanbagabas/go-osc52/v2 v2.0.1/go.mod"
	"github.com/charmbracelet/bubbles v1.0.0"
	"github.com/charmbracelet/bubbles v1.0.0/go.mod"
	"github.com/charmbracelet/bubbletea v1.3.10"
	"github.com/charmbracelet/bubbletea v1.3.10/go.mod"
	"github.com/charmbracelet/colorprofile v0.4.3"
	"github.com/charmbracelet/colorprofile v0.4.3/go.mod"
	"github.com/charmbracelet/lipgloss v1.1.0"
	"github.com/charmbracelet/lipgloss v1.1.0/go.mod"
	"github.com/charmbracelet/log v1.0.0"
	"github.com/charmbracelet/log v1.0.0/go.mod"
	"github.com/charmbracelet/x/ansi v0.11.9"
	"github.com/charmbracelet/x/ansi v0.11.9/go.mod"
	"github.com/charmbracelet/x/cellbuf v0.0.15"
	"github.com/charmbracelet/x/cellbuf v0.0.15/go.mod"
	"github.com/charmbracelet/x/term v0.2.2"
	"github.com/charmbracelet/x/term v0.2.2/go.mod"
	"github.com/clipperhouse/displaywidth v0.11.0"
	"github.com/clipperhouse/displaywidth v0.11.0/go.mod"
	"github.com/clipperhouse/uax29/v2 v2.7.0"
	"github.com/clipperhouse/uax29/v2 v2.7.0/go.mod"
	"github.com/cloudflare/circl v1.6.5"
	"github.com/cloudflare/circl v1.6.5/go.mod"
	"github.com/cpuguy83/go-md2man/v2 v2.0.6/go.mod"
	"github.com/creack/pty v1.1.9/go.mod"
	"github.com/danielgtaylor/huma/v2 v2.39.1"
	"github.com/danielgtaylor/huma/v2 v2.39.1/go.mod"
	"github.com/davecgh/go-spew v1.1.0/go.mod"
	"github.com/davecgh/go-spew v1.1.1/go.mod"
	"github.com/dlclark/regexp2/v2 v2.9.1"
	"github.com/dlclark/regexp2/v2 v2.9.1/go.mod"
	"github.com/duxlabs-dev/dux-go v1.6.3-0.20261216154352-fb41940152d7"
	"github.com/duxlabs-dev/dux-go v1.6.3-0.20261216154352-fb41940152d7/go.mod"
	"github.com/duxlabs-dev/dux-gop v1.6.3-0.20261215172029-fc878a9776de"
	"github.com/duxlabs-dev/dux-gop v1.6.3-0.20261215172029-fc878a9776de/go.mod"
	"github.com/duxlabs-dev/dux-icons v0.4.2-0.20261218165525-ca8465f1ab1d"
	"github.com/duxlabs-dev/dux-icons v0.4.2-0.20261218165525-ca8465f1ab1d/go.mod"
	"github.com/ebitengine/purego v0.11.3"
	"github.com/ebitengine/purego v0.11.3/go.mod"
	"github.com/emirpasic/gods v1.18.1"
	"github.com/emirpasic/gods v1.18.1/go.mod"
	"github.com/erikgeiser/coninput v0.0.0-20211004153227-1c3628e74d0f"
	"github.com/erikgeiser/coninput v0.0.0-20211004153227-1c3628e74d0f/go.mod"
	"github.com/fogleman/gg v1.3.0"
	"github.com/fogleman/gg v1.3.0/go.mod"
	"github.com/fsnotify/fsnotify v1.10.1"
	"github.com/fsnotify/fsnotify v1.10.1/go.mod"
	"github.com/fxamacker/cbor/v2 v2.9.6"
	"github.com/fxamacker/cbor/v2 v2.9.6/go.mod"
	"github.com/gliderlabs/ssh v0.3.8"
	"github.com/gliderlabs/ssh v0.3.8/go.mod"
	"github.com/go-chi/chi/v5 v5.3.2"
	"github.com/go-chi/chi/v5 v5.3.2/go.mod"
	"github.com/go-git/gcfg/v2 v2.0.2"
	"github.com/go-git/gcfg/v2 v2.0.2/go.mod"
	"github.com/go-git/go-billy/v6 v6.0.0-beta.1"
	"github.com/go-git/go-billy/v6 v6.0.0-beta.1/go.mod"
	"github.com/go-git/go-git-fixtures/v6 v6.0.0-alpha.1"
	"github.com/go-git/go-git-fixtures/v6 v6.0.0-alpha.1/go.mod"
	"github.com/go-git/go-git/v6 v6.0.0-beta.1"
	"github.com/go-git/go-git/v6 v6.0.0-beta.1/go.mod"
	"github.com/go-logfmt/logfmt v0.6.1"
	"github.com/go-logfmt/logfmt v0.6.1/go.mod"
	"github.com/go-ole/go-ole v1.2.6/go.mod"
	"github.com/go-ole/go-ole v1.3.0"
	"github.com/go-ole/go-ole v1.3.0/go.mod"
	"github.com/godbus/dbus/v5 v5.1.0/go.mod"
	"github.com/godbus/dbus/v5 v5.2.4"
	"github.com/godbus/dbus/v5 v5.2.4/go.mod"
	"github.com/golang/freetype v0.0.0-20170609003504-e2365dfdc4a0"
	"github.com/golang/freetype v0.0.0-20170609003504-e2365dfdc4a0/go.mod"
	"github.com/google/go-cmp v0.7.0"
	"github.com/google/go-cmp v0.7.0/go.mod"
	"github.com/google/uuid v1.3.0/go.mod"
	"github.com/google/uuid v1.6.0"
	"github.com/google/uuid v1.6.0/go.mod"
	"github.com/hexops/gotextdiff v1.0.3"
	"github.com/hexops/gotextdiff v1.0.3/go.mod"
	"github.com/holoplot/go-evdev v0.0.0-20260909133534-d873ed210bda"
	"github.com/holoplot/go-evdev v0.0.0-20260909133534-d873ed210bda/go.mod"
	"github.com/inconshreveable/mousetrap v1.1.0"
	"github.com/inconshreveable/mousetrap v1.1.0/go.mod"
	"github.com/kevinburke/ssh_config v1.6.0"
	"github.com/kevinburke/ssh_config v1.6.0/go.mod"
	"github.com/klauspost/compress v1.20.3"
	"github.com/klauspost/compress v1.20.3/go.mod"
	"github.com/kr/pretty v0.1.0/go.mod"
	"github.com/kr/pretty v0.3.1"
	"github.com/kr/pretty v0.3.1/go.mod"
	"github.com/kr/pty v1.1.1/go.mod"
	"github.com/kr/text v0.1.0/go.mod"
	"github.com/kr/text v0.2.0"
	"github.com/kr/text v0.2.0/go.mod"
	"github.com/lucasb-eyer/go-colorful v1.4.1"
	"github.com/lucasb-eyer/go-colorful v1.4.1/go.mod"
	"github.com/lufia/plan9stats v0.0.0-20260802145828-341c2f0c90b5"
	"github.com/lufia/plan9stats v0.0.0-20260802145828-341c2f0c90b5/go.mod"
	"github.com/mattn/go-isatty v0.0.24"
	"github.com/mattn/go-isatty v0.0.24/go.mod"
	"github.com/mattn/go-localereader v0.0.2-0.20220822084749-2491eb6c1c75"
	"github.com/mattn/go-localereader v0.0.2-0.20220822084749-2491eb6c1c75/go.mod"
	"github.com/mattn/go-runewidth v0.0.31"
	"github.com/mattn/go-runewidth v0.0.31/go.mod"
	"github.com/muesli/ansi v0.0.0-20230316100256-276c6243b2f6"
	"github.com/muesli/ansi v0.0.0-20230316100256-276c6243b2f6/go.mod"
	"github.com/muesli/cancelreader v0.2.2"
	"github.com/muesli/cancelreader v0.2.2/go.mod"
	"github.com/muesli/termenv v0.16.0"
	"github.com/muesli/termenv v0.16.0/go.mod"
	"github.com/pilebones/go-udev v0.10.0"
	"github.com/pilebones/go-udev v0.10.0/go.mod"
	"github.com/pjbgf/sha1cd v0.7.0"
	"github.com/pjbgf/sha1cd v0.7.0/go.mod"
	"github.com/pkg/diff v0.0.0-20210226163009-20ebb0f2a09e/go.mod"
	"github.com/pkg/errors v0.9.1"
	"github.com/pkg/errors v0.9.1/go.mod"
	"github.com/pmezard/go-difflib v1.0.0/go.mod"
	"github.com/power-devops/perfstat v0.0.0-20260916203055-22a1a467d9f0"
	"github.com/power-devops/perfstat v0.0.0-20260916203055-22a1a467d9f0/go.mod"
	"github.com/rivo/uniseg v0.4.7"
	"github.com/rivo/uniseg v0.4.7/go.mod"
	"github.com/rogpeppe/go-internal v1.16.0"
	"github.com/rogpeppe/go-internal v1.16.0/go.mod"
	"github.com/rogpeppe/go-internal v1.9.0/go.mod"
	"github.com/russross/blackfriday/v2 v2.1.0/go.mod"
	"github.com/sblinch/kdl-go v0.0.0-20260121213736-8b7053306ca6"
	"github.com/sblinch/kdl-go v0.0.0-20260121213736-8b7053306ca6/go.mod"
	"github.com/sergi/go-diff v1.4.0"
	"github.com/sergi/go-diff v1.4.0/go.mod"
	"github.com/shirou/gopsutil/v4 v4.26.9"
	"github.com/shirou/gopsutil/v4 v4.26.9/go.mod"
	"github.com/spf13/afero v1.15.0"
	"github.com/spf13/afero v1.15.0/go.mod"
	"github.com/spf13/cobra v1.10.2"
	"github.com/spf13/cobra v1.10.2/go.mod"
	"github.com/spf13/pflag v1.0.10"
	"github.com/spf13/pflag v1.0.10/go.mod"
	"github.com/spf13/pflag v1.0.9/go.mod"
	"github.com/srwiley/oksvg v0.0.0-20221011165216-be6e8873101c"
	"github.com/srwiley/oksvg v0.0.0-20221011165216-be6e8873101c/go.mod"
	"github.com/srwiley/rasterx v0.0.0-20220730225603-2ab79fcdd4ef"
	"github.com/srwiley/rasterx v0.0.0-20220730225603-2ab79fcdd4ef/go.mod"
	"github.com/stretchr/objx v0.1.0/go.mod"
	"github.com/stretchr/objx v0.8.0"
	"github.com/stretchr/objx v0.8.0/go.mod"
	"github.com/stretchr/testify v1.12.1"
	"github.com/stretchr/testify v1.12.1/go.mod"
	"github.com/stretchr/testify v1.4.0/go.mod"
	"github.com/tklauser/go-sysconf v0.4.0"
	"github.com/tklauser/go-sysconf v0.4.0/go.mod"
	"github.com/tklauser/numcpus v0.12.0"
	"github.com/tklauser/numcpus v0.12.0/go.mod"
	"github.com/x448/float16 v0.8.4"
	"github.com/x448/float16 v0.8.4/go.mod"
	"github.com/xo/terminfo v1.2.0"
	"github.com/xo/terminfo v1.2.0/go.mod"
	"github.com/yeqown/go-qrcode/v2 v2.3.0"
	"github.com/yeqown/go-qrcode/v2 v2.3.0/go.mod"
	"github.com/yeqown/go-qrcode/writer/standard v1.4.0"
	"github.com/yeqown/go-qrcode/writer/standard v1.4.0/go.mod"
	"github.com/yeqown/reedsolomon v1.0.0"
	"github.com/yeqown/reedsolomon v1.0.0/go.mod"
	"github.com/yuin/goldmark v1.8.6"
	"github.com/yuin/goldmark v1.8.6/go.mod"
	"github.com/yusufpapurcu/wmi v1.2.4"
	"github.com/yusufpapurcu/wmi v1.2.4/go.mod"
	"go.etcd.io/bbolt v1.5.0"
	"go.etcd.io/bbolt v1.5.0/go.mod"
	"go.yaml.in/yaml/v3 v3.0.4/go.mod"
	"go.yaml.in/yaml/v3 v3.0.5"
	"go.yaml.in/yaml/v3 v3.0.5/go.mod"
	"golang.org/x/crypto v0.58.0"
	"golang.org/x/crypto v0.58.0/go.mod"
	"golang.org/x/exp v0.0.0-20261014143641-f0251eb4aa3e"
	"golang.org/x/exp v0.0.0-20261014143641-f0251eb4aa3e/go.mod"
	"golang.org/x/image v0.47.0"
	"golang.org/x/image v0.47.0/go.mod"
	"golang.org/x/net v0.61.0"
	"golang.org/x/net v0.61.0/go.mod"
	"golang.org/x/sync v0.24.0"
	"golang.org/x/sync v0.24.0/go.mod"
	"golang.org/x/sys v0.0.0-20190916202348-b4ddaad3f8a3/go.mod"
	"golang.org/x/sys v0.0.0-20201204225414-ed752295db88/go.mod"
	"golang.org/x/sys v0.0.0-20210809222454-d867a43fc93e/go.mod"
	"golang.org/x/sys v0.1.0/go.mod"
	"golang.org/x/sys v0.49.0"
	"golang.org/x/sys v0.49.0/go.mod"
	"golang.org/x/term v0.47.0"
	"golang.org/x/term v0.47.0/go.mod"
	"golang.org/x/text v0.43.0"
	"golang.org/x/text v0.43.0/go.mod"
	"gopkg.in/check.v1 v0.0.0-20161208181325-20d25e280405/go.mod"
	"gopkg.in/check.v1 v1.0.0-20190902080502-41f04d3bba15"
	"gopkg.in/check.v1 v1.0.0-20190902080502-41f04d3bba15/go.mod"
	"gopkg.in/yaml.v2 v2.2.2/go.mod"
	"gopkg.in/yaml.v2 v2.4.0/go.mod"
	"gopkg.in/yaml.v3 v3.0.1"
	"gopkg.in/yaml.v3 v3.0.1/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/duxlabs-dev/dux-shell/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	https://github.com/duxlabs-dev/dux-qml-common/archive/${COMMON_COMMIT}.tar.gz -> dux-qml-common-${COMMON_COMMIT:0:8}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"
S="${WORKDIR}/dux-shell-${PV}"

LICENSE="MIT"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD BSD-2 ISC MPL-2.0"
SLOT="0"
KEYWORDS="amd64"
IUSE="+niri"

RDEPEND="
	dev-qt/qtmultimedia:6[qml]
	gui-libs/dux-qt-runtime
	media-sound/cava
	sys-apps/accountsservice
	x11-misc/matugen
	niri? (
		gui-terms/alacritty
		gui-wm/niri
		sys-apps/dbus
		x11-misc/dex
	)
"
BDEPEND="
	>=dev-lang/go-1.27.3
"

src_prepare() {
	default
	rmdir dux-qml-common || die
	mv ../dux-qml-common-${COMMON_COMMIT} dux-qml-common || die

	# yoiCore: lock the screen before sleep and after 10 minutes without use
	local spec=quickshell/Common/settings/SettingsSpec.js
	sed -i -e '/^    \(ac\|battery\)LockTimeout: {$/,/^    }/s/def: 0$/def: 600/' \
		-e '/^    lockBeforeSuspend: {$/,/^    }/s/def: false$/def: true/' ${spec} || die
	[[ $(grep -A1 -E '^    (acLockTimeout|batteryLockTimeout|lockBeforeSuspend): ' ${spec} |
		grep -cE 'def: (600|true)$') == 3 ]] || die
}

src_compile() {
	emake -C core sync-shell
	cd core || die
	# distro_binary: no self-update; the runtime comes from gui-libs/dux-qt-runtime
	CGO_ENABLED=0 ego build -tags 'distro_binary withshell' \
		-ldflags "-X main.Version=${PV} -X main.commit=yoicore" -o bin/dms ./cmd/dms
	local s
	for s in bash zsh fish; do
		./bin/dms completion ${s} > dms.${s} || die
	done
}

src_install() {
	dobin core/bin/dms
	newbashcomp core/dms.bash dms
	newzshcomp core/dms.zsh _dms
	newfishcomp core/dms.fish dms.fish
	domenu assets/*.desktop
	doicon -s scalable assets/dev.duxlabs.shell.svg
	if use niri; then
		# yoiCore: a session of niri with this shell and its own configuration,
		# next to the one of niri; copied for new users at the first start
		cd core/internal/config/embedded || die
		sed -i -e 's/{{TERMINAL_COMMAND}}/alacritty/' niri.kdl niri-binds.kdl || die
		# "dms", not "niri": this shell locks the screen itself, without swayidle
		echo 'spawn-at-startup "dex" "--autostart" "--environment" "dms"' >> niri.kdl || die
		insinto /usr/share/dms/niri
		newins niri.kdl dms.kdl
		insinto /usr/share/dms/niri/dms
		local f
		for f in niri-*.kdl; do
			newins ${f} ${f#niri-}
		done
		newbin - niri-dms-session <<-'EOF'
			#!/bin/sh
			config="${XDG_CONFIG_HOME:-$HOME/.config}/niri"
			[ -e "$config/dms.kdl" ] || { mkdir -p "$config" && cp -rn /usr/share/dms/niri/* "$config"; }
			exec dbus-run-session niri --session --config "$config/dms.kdl" -- dms run
		EOF
		insinto /usr/share/wayland-sessions
		newins - niri-dms.desktop <<-EOF
			[Desktop Entry]
			Name=Niri with Dank Material Shell
			Comment=Scrollable tiling Wayland compositor with a complete shell
			Exec=niri-dms-session
			Type=Application
			DesktopNames=niri
		EOF
		cd "${S}" || die
	fi
	# yoiCore: the polkit rules are left out, they let the wheel group run
	# parts of dms as root without a password
	dodoc README.md
}

pkg_postinst() {
	xdg_pkg_postinst
	elog "Start it from the configuration of the compositor with: dms run"
}
