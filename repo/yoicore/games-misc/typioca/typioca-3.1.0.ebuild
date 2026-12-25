# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Typing test for the terminal"
HOMEPAGE="https://github.com/bloznelis/typioca"

EGO_SUM=(
	"github.com/BurntSushi/toml v1.4.0"
	"github.com/BurntSushi/toml v1.4.0/go.mod"
	"github.com/anmitsu/go-shlex v0.0.0-20200514113438-38f4b401e2be"
	"github.com/anmitsu/go-shlex v0.0.0-20200514113438-38f4b401e2be/go.mod"
	"github.com/aymanbagabas/go-osc52/v2 v2.0.1"
	"github.com/aymanbagabas/go-osc52/v2 v2.0.1/go.mod"
	"github.com/charmbracelet/bubbles v0.20.0"
	"github.com/charmbracelet/bubbles v0.20.0/go.mod"
	"github.com/charmbracelet/bubbletea v1.1.1"
	"github.com/charmbracelet/bubbletea v1.1.1/go.mod"
	"github.com/charmbracelet/keygen v0.5.1"
	"github.com/charmbracelet/keygen v0.5.1/go.mod"
	"github.com/charmbracelet/lipgloss v0.13.0"
	"github.com/charmbracelet/lipgloss v0.13.0/go.mod"
	"github.com/charmbracelet/log v0.4.0"
	"github.com/charmbracelet/log v0.4.0/go.mod"
	"github.com/charmbracelet/ssh v0.0.0-20240725163421-eb71b85b27aa"
	"github.com/charmbracelet/ssh v0.0.0-20240725163421-eb71b85b27aa/go.mod"
	"github.com/charmbracelet/wish v1.4.3"
	"github.com/charmbracelet/wish v1.4.3/go.mod"
	"github.com/charmbracelet/x/ansi v0.2.3"
	"github.com/charmbracelet/x/ansi v0.2.3/go.mod"
	"github.com/charmbracelet/x/conpty v0.1.0"
	"github.com/charmbracelet/x/conpty v0.1.0/go.mod"
	"github.com/charmbracelet/x/errors v0.0.0-20240508181413-e8d8b6e2de86"
	"github.com/charmbracelet/x/errors v0.0.0-20240508181413-e8d8b6e2de86/go.mod"
	"github.com/charmbracelet/x/input v0.2.0"
	"github.com/charmbracelet/x/input v0.2.0/go.mod"
	"github.com/charmbracelet/x/term v0.2.0"
	"github.com/charmbracelet/x/term v0.2.0/go.mod"
	"github.com/charmbracelet/x/termios v0.1.0"
	"github.com/charmbracelet/x/termios v0.1.0/go.mod"
	"github.com/cpuguy83/go-md2man/v2 v2.0.4/go.mod"
	"github.com/creack/pty v1.1.21"
	"github.com/creack/pty v1.1.21/go.mod"
	"github.com/davecgh/go-spew v1.1.1"
	"github.com/davecgh/go-spew v1.1.1/go.mod"
	"github.com/erikgeiser/coninput v0.0.0-20211004153227-1c3628e74d0f"
	"github.com/erikgeiser/coninput v0.0.0-20211004153227-1c3628e74d0f/go.mod"
	"github.com/go-logfmt/logfmt v0.6.0"
	"github.com/go-logfmt/logfmt v0.6.0/go.mod"
	"github.com/guptarohit/asciigraph v0.7.1"
	"github.com/guptarohit/asciigraph v0.7.1/go.mod"
	"github.com/inconshreveable/mousetrap v1.1.0"
	"github.com/inconshreveable/mousetrap v1.1.0/go.mod"
	"github.com/kirsle/configdir v0.0.0-20170128060238-e45d2f54772f"
	"github.com/kirsle/configdir v0.0.0-20170128060238-e45d2f54772f/go.mod"
	"github.com/lucasb-eyer/go-colorful v1.2.0"
	"github.com/lucasb-eyer/go-colorful v1.2.0/go.mod"
	"github.com/mattn/go-isatty v0.0.20"
	"github.com/mattn/go-isatty v0.0.20/go.mod"
	"github.com/mattn/go-localereader v0.0.1"
	"github.com/mattn/go-localereader v0.0.1/go.mod"
	"github.com/mattn/go-runewidth v0.0.12/go.mod"
	"github.com/mattn/go-runewidth v0.0.16"
	"github.com/mattn/go-runewidth v0.0.16/go.mod"
	"github.com/muesli/ansi v0.0.0-20230316100256-276c6243b2f6"
	"github.com/muesli/ansi v0.0.0-20230316100256-276c6243b2f6/go.mod"
	"github.com/muesli/cancelreader v0.2.2"
	"github.com/muesli/cancelreader v0.2.2/go.mod"
	"github.com/muesli/reflow v0.3.0"
	"github.com/muesli/reflow v0.3.0/go.mod"
	"github.com/muesli/termenv v0.15.3-0.20240509142007-81b8f94111d5"
	"github.com/muesli/termenv v0.15.3-0.20240509142007-81b8f94111d5/go.mod"
	"github.com/pmezard/go-difflib v1.0.0"
	"github.com/pmezard/go-difflib v1.0.0/go.mod"
	"github.com/rivo/uniseg v0.1.0/go.mod"
	"github.com/rivo/uniseg v0.2.0/go.mod"
	"github.com/rivo/uniseg v0.4.7"
	"github.com/rivo/uniseg v0.4.7/go.mod"
	"github.com/russross/blackfriday/v2 v2.1.0/go.mod"
	"github.com/spf13/cobra v1.8.1"
	"github.com/spf13/cobra v1.8.1/go.mod"
	"github.com/spf13/pflag v1.0.5"
	"github.com/spf13/pflag v1.0.5/go.mod"
	"github.com/stretchr/testify v1.9.0"
	"github.com/stretchr/testify v1.9.0/go.mod"
	"github.com/xo/terminfo v0.0.0-20220910002029-abceb7e1c41e"
	"github.com/xo/terminfo v0.0.0-20220910002029-abceb7e1c41e/go.mod"
	"golang.org/x/crypto v0.26.0"
	"golang.org/x/crypto v0.26.0/go.mod"
	"golang.org/x/exp v0.0.0-20231006140011-7918f672742d"
	"golang.org/x/exp v0.0.0-20231006140011-7918f672742d/go.mod"
	"golang.org/x/sync v0.8.0"
	"golang.org/x/sync v0.8.0/go.mod"
	"golang.org/x/sys v0.0.0-20210809222454-d867a43fc93e/go.mod"
	"golang.org/x/sys v0.24.0"
	"golang.org/x/sys v0.24.0/go.mod"
	"golang.org/x/sys v0.6.0/go.mod"
	"golang.org/x/term v0.23.0"
	"golang.org/x/term v0.23.0/go.mod"
	"golang.org/x/text v0.17.0"
	"golang.org/x/text v0.17.0/go.mod"
	"gopkg.in/check.v1 v0.0.0-20161208181325-20d25e280405/go.mod"
	"gopkg.in/yaml.v3 v3.0.1"
	"gopkg.in/yaml.v3 v3.0.1/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/bloznelis/typioca/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="MIT"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD ISC"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.22.1
"

src_compile() {
	ego build -o typioca -ldflags "-X github.com/bloznelis/typioca/cmd.Version=${PV}"
}

src_install() {
	dobin typioca
	einstalldocs
}
