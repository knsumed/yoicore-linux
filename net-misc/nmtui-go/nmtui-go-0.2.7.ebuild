# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Wi-Fi manager for the terminal, on top of NetworkManager"
HOMEPAGE="https://github.com/doeixd/nmtui-go"

EGO_SUM=(
	"github.com/atotto/clipboard v0.1.4"
	"github.com/atotto/clipboard v0.1.4/go.mod"
	"github.com/aymanbagabas/go-osc52/v2 v2.0.1"
	"github.com/aymanbagabas/go-osc52/v2 v2.0.1/go.mod"
	"github.com/charmbracelet/bubbles v0.18.0"
	"github.com/charmbracelet/bubbles v0.18.0/go.mod"
	"github.com/charmbracelet/bubbletea v0.26.6"
	"github.com/charmbracelet/bubbletea v0.26.6/go.mod"
	"github.com/charmbracelet/lipgloss v0.12.1"
	"github.com/charmbracelet/lipgloss v0.12.1/go.mod"
	"github.com/charmbracelet/x/ansi v0.1.4"
	"github.com/charmbracelet/x/ansi v0.1.4/go.mod"
	"github.com/charmbracelet/x/input v0.1.0"
	"github.com/charmbracelet/x/input v0.1.0/go.mod"
	"github.com/charmbracelet/x/term v0.1.1"
	"github.com/charmbracelet/x/term v0.1.1/go.mod"
	"github.com/charmbracelet/x/windows v0.1.0"
	"github.com/charmbracelet/x/windows v0.1.0/go.mod"
	"github.com/erikgeiser/coninput v0.0.0-20211004153227-1c3628e74d0f"
	"github.com/erikgeiser/coninput v0.0.0-20211004153227-1c3628e74d0f/go.mod"
	"github.com/kylelemons/godebug v1.1.0"
	"github.com/kylelemons/godebug v1.1.0/go.mod"
	"github.com/lucasb-eyer/go-colorful v1.2.0"
	"github.com/lucasb-eyer/go-colorful v1.2.0/go.mod"
	"github.com/mattn/go-isatty v0.0.20"
	"github.com/mattn/go-isatty v0.0.20/go.mod"
	"github.com/mattn/go-localereader v0.0.1"
	"github.com/mattn/go-localereader v0.0.1/go.mod"
	"github.com/mattn/go-runewidth v0.0.12/go.mod"
	"github.com/mattn/go-runewidth v0.0.15"
	"github.com/mattn/go-runewidth v0.0.15/go.mod"
	"github.com/muesli/ansi v0.0.0-20230316100256-276c6243b2f6"
	"github.com/muesli/ansi v0.0.0-20230316100256-276c6243b2f6/go.mod"
	"github.com/muesli/cancelreader v0.2.2"
	"github.com/muesli/cancelreader v0.2.2/go.mod"
	"github.com/muesli/reflow v0.3.0"
	"github.com/muesli/reflow v0.3.0/go.mod"
	"github.com/muesli/termenv v0.15.2"
	"github.com/muesli/termenv v0.15.2/go.mod"
	"github.com/rivo/uniseg v0.1.0/go.mod"
	"github.com/rivo/uniseg v0.2.0/go.mod"
	"github.com/rivo/uniseg v0.4.7"
	"github.com/rivo/uniseg v0.4.7/go.mod"
	"github.com/sahilm/fuzzy v0.1.1-0.20230530133925-c48e322e2a8f"
	"github.com/sahilm/fuzzy v0.1.1-0.20230530133925-c48e322e2a8f/go.mod"
	"github.com/xo/terminfo v0.0.0-20220910002029-abceb7e1c41e"
	"github.com/xo/terminfo v0.0.0-20220910002029-abceb7e1c41e/go.mod"
	"golang.org/x/exp v0.0.0-20220909182711-5c715a9e8561"
	"golang.org/x/exp v0.0.0-20220909182711-5c715a9e8561/go.mod"
	"golang.org/x/sync v0.7.0"
	"golang.org/x/sync v0.7.0/go.mod"
	"golang.org/x/sys v0.0.0-20210809222454-d867a43fc93e/go.mod"
	"golang.org/x/sys v0.21.0"
	"golang.org/x/sys v0.21.0/go.mod"
	"golang.org/x/sys v0.6.0/go.mod"
	"golang.org/x/text v0.3.8"
	"golang.org/x/text v0.3.8/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/doeixd/nmtui-go/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="MIT"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	net-misc/networkmanager
"
BDEPEND="
	>=dev-lang/go-1.24.4
"

src_compile() {
	ego build -o bin/nmtui-go -ldflags "-X main.Version=${PV}" ./cmd
}

src_install() {
	dobin bin/*
	einstalldocs
}
