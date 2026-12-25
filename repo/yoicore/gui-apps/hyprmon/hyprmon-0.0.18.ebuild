# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Monitor configuration for Hyprland in the terminal"
HOMEPAGE="https://github.com/erans/hyprmon"

EGO_SUM=(
	"github.com/atotto/clipboard v0.1.4"
	"github.com/atotto/clipboard v0.1.4/go.mod"
	"github.com/aymanbagabas/go-osc52/v2 v2.0.1"
	"github.com/aymanbagabas/go-osc52/v2 v2.0.1/go.mod"
	"github.com/charmbracelet/bubbles v1.0.1"
	"github.com/charmbracelet/bubbles v1.0.1/go.mod"
	"github.com/charmbracelet/bubbletea v1.3.11"
	"github.com/charmbracelet/bubbletea v1.3.11/go.mod"
	"github.com/charmbracelet/colorprofile v0.4.1"
	"github.com/charmbracelet/colorprofile v0.4.1/go.mod"
	"github.com/charmbracelet/lipgloss v1.1.1"
	"github.com/charmbracelet/lipgloss v1.1.1/go.mod"
	"github.com/charmbracelet/x/ansi v0.11.6"
	"github.com/charmbracelet/x/ansi v0.11.6/go.mod"
	"github.com/charmbracelet/x/cellbuf v0.0.15"
	"github.com/charmbracelet/x/cellbuf v0.0.15/go.mod"
	"github.com/charmbracelet/x/term v0.2.2"
	"github.com/charmbracelet/x/term v0.2.2/go.mod"
	"github.com/clipperhouse/displaywidth v0.9.0"
	"github.com/clipperhouse/displaywidth v0.9.0/go.mod"
	"github.com/clipperhouse/stringish v0.1.1"
	"github.com/clipperhouse/stringish v0.1.1/go.mod"
	"github.com/clipperhouse/uax29/v2 v2.5.0"
	"github.com/clipperhouse/uax29/v2 v2.5.0/go.mod"
	"github.com/erikgeiser/coninput v0.0.0-20211004153227-1c3628e74d0f"
	"github.com/erikgeiser/coninput v0.0.0-20211004153227-1c3628e74d0f/go.mod"
	"github.com/lucasb-eyer/go-colorful v1.3.0"
	"github.com/lucasb-eyer/go-colorful v1.3.0/go.mod"
	"github.com/mattn/go-isatty v0.0.20"
	"github.com/mattn/go-isatty v0.0.20/go.mod"
	"github.com/mattn/go-localereader v0.0.1"
	"github.com/mattn/go-localereader v0.0.1/go.mod"
	"github.com/mattn/go-runewidth v0.0.19"
	"github.com/mattn/go-runewidth v0.0.19/go.mod"
	"github.com/muesli/ansi v0.0.0-20230316100256-276c6243b2f6"
	"github.com/muesli/ansi v0.0.0-20230316100256-276c6243b2f6/go.mod"
	"github.com/muesli/cancelreader v0.2.2"
	"github.com/muesli/cancelreader v0.2.2/go.mod"
	"github.com/muesli/termenv v0.16.0"
	"github.com/muesli/termenv v0.16.0/go.mod"
	"github.com/rivo/uniseg v0.4.7"
	"github.com/rivo/uniseg v0.4.7/go.mod"
	"github.com/xo/terminfo v0.0.0-20220910002029-abceb7e1c41e"
	"github.com/xo/terminfo v0.0.0-20220910002029-abceb7e1c41e/go.mod"
	"golang.org/x/exp v0.0.0-20231006140011-7918f672742d"
	"golang.org/x/exp v0.0.0-20231006140011-7918f672742d/go.mod"
	"golang.org/x/sys v0.0.0-20210809222454-d867a43fc93e/go.mod"
	"golang.org/x/sys v0.51.0"
	"golang.org/x/sys v0.51.0/go.mod"
	"golang.org/x/sys v0.6.0/go.mod"
	"golang.org/x/term v0.49.0"
	"golang.org/x/term v0.49.0/go.mod"
	"golang.org/x/text v0.3.8"
	"golang.org/x/text v0.3.8/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/erans/hyprmon/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="Apache-2.0"
# Dependent module licenses
LICENSE+=" BSD MIT"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	gui-wm/hyprland
"
BDEPEND="
	>=dev-lang/go-1.26.0
"

src_compile() {
	ego build -o hyprmon -ldflags "-X main.Version=${PV}"
}

src_install() {
	dobin hyprmon
	einstalldocs
}
