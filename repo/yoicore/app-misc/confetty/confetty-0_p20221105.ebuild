# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="6c6f1b5b605f78c3ed3bab2d2a1357c0dd794221"

inherit go-module

DESCRIPTION="Confetti in the terminal"
HOMEPAGE="https://github.com/maaslalani/confetty"

EGO_SUM=(
	"github.com/aymanbagabas/go-osc52 v1.0.3/go.mod"
	"github.com/aymanbagabas/go-osc52 v1.2.1"
	"github.com/aymanbagabas/go-osc52 v1.2.1/go.mod"
	"github.com/charmbracelet/bubbletea v0.20.0"
	"github.com/charmbracelet/bubbletea v0.20.0/go.mod"
	"github.com/charmbracelet/bubbletea v0.21.1-0.20220623121936-ca32c4c62873"
	"github.com/charmbracelet/bubbletea v0.21.1-0.20220623121936-ca32c4c62873/go.mod"
	"github.com/charmbracelet/bubbletea v0.22.1"
	"github.com/charmbracelet/bubbletea v0.22.1/go.mod"
	"github.com/charmbracelet/bubbletea v0.22.2-0.20221016150627-cbe309d6241c"
	"github.com/charmbracelet/bubbletea v0.22.2-0.20221016150627-cbe309d6241c/go.mod"
	"github.com/charmbracelet/harmonica v0.2.0"
	"github.com/charmbracelet/harmonica v0.2.0/go.mod"
	"github.com/charmbracelet/lipgloss v0.5.0"
	"github.com/charmbracelet/lipgloss v0.5.0/go.mod"
	"github.com/charmbracelet/lipgloss v0.5.1-0.20220407020210-a86f21a0ae43"
	"github.com/charmbracelet/lipgloss v0.5.1-0.20220407020210-a86f21a0ae43/go.mod"
	"github.com/charmbracelet/lipgloss v0.6.0"
	"github.com/charmbracelet/lipgloss v0.6.0/go.mod"
	"github.com/containerd/console v1.0.3"
	"github.com/containerd/console v1.0.3/go.mod"
	"github.com/lucasb-eyer/go-colorful v1.2.0"
	"github.com/lucasb-eyer/go-colorful v1.2.0/go.mod"
	"github.com/mattn/go-isatty v0.0.14"
	"github.com/mattn/go-isatty v0.0.14/go.mod"
	"github.com/mattn/go-isatty v0.0.16"
	"github.com/mattn/go-isatty v0.0.16/go.mod"
	"github.com/mattn/go-localereader v0.0.1"
	"github.com/mattn/go-localereader v0.0.1/go.mod"
	"github.com/mattn/go-runewidth v0.0.10/go.mod"
	"github.com/mattn/go-runewidth v0.0.12/go.mod"
	"github.com/mattn/go-runewidth v0.0.13"
	"github.com/mattn/go-runewidth v0.0.13/go.mod"
	"github.com/mattn/go-runewidth v0.0.14"
	"github.com/mattn/go-runewidth v0.0.14/go.mod"
	"github.com/muesli/ansi v0.0.0-20211018074035-2e021307bc4b"
	"github.com/muesli/ansi v0.0.0-20211018074035-2e021307bc4b/go.mod"
	"github.com/muesli/ansi v0.0.0-20211031195517-c9f0611b6c70"
	"github.com/muesli/ansi v0.0.0-20211031195517-c9f0611b6c70/go.mod"
	"github.com/muesli/cancelreader v0.2.1"
	"github.com/muesli/cancelreader v0.2.1/go.mod"
	"github.com/muesli/cancelreader v0.2.2"
	"github.com/muesli/cancelreader v0.2.2/go.mod"
	"github.com/muesli/reflow v0.2.1-0.20210115123740-9e1d0d53df68/go.mod"
	"github.com/muesli/reflow v0.3.0"
	"github.com/muesli/reflow v0.3.0/go.mod"
	"github.com/muesli/termenv v0.11.1-0.20220204035834-5ac8409525e0/go.mod"
	"github.com/muesli/termenv v0.11.1-0.20220212125758-44cd13922739"
	"github.com/muesli/termenv v0.11.1-0.20220212125758-44cd13922739/go.mod"
	"github.com/muesli/termenv v0.13.0"
	"github.com/muesli/termenv v0.13.0/go.mod"
	"github.com/rivo/uniseg v0.1.0/go.mod"
	"github.com/rivo/uniseg v0.2.0"
	"github.com/rivo/uniseg v0.2.0/go.mod"
	"github.com/rivo/uniseg v0.4.2"
	"github.com/rivo/uniseg v0.4.2/go.mod"
	"golang.org/x/sys v0.0.0-20201119102817-f84b799fce68/go.mod"
	"golang.org/x/sys v0.0.0-20210124154548-22da62e12c0c/go.mod"
	"golang.org/x/sys v0.0.0-20210615035016-665e8c7367d1/go.mod"
	"golang.org/x/sys v0.0.0-20210630005230-0f9fa26af87c"
	"golang.org/x/sys v0.0.0-20210630005230-0f9fa26af87c/go.mod"
	"golang.org/x/sys v0.0.0-20220204135822-1c1b9b1eba6a/go.mod"
	"golang.org/x/sys v0.0.0-20220209214540-3681064d5158"
	"golang.org/x/sys v0.0.0-20220209214540-3681064d5158/go.mod"
	"golang.org/x/sys v0.0.0-20220811171246-fbc7d0a398ab/go.mod"
	"golang.org/x/sys v0.1.0"
	"golang.org/x/sys v0.1.0/go.mod"
	"golang.org/x/term v0.0.0-20210422114643-f5beecf764ed"
	"golang.org/x/term v0.0.0-20210422114643-f5beecf764ed/go.mod"
	"golang.org/x/term v0.0.0-20210927222741-03fcf44c2211"
	"golang.org/x/term v0.0.0-20210927222741-03fcf44c2211/go.mod"
	"golang.org/x/term v0.0.0-20221017184919-83659145692c"
	"golang.org/x/term v0.0.0-20221017184919-83659145692c/go.mod"
	"golang.org/x/text v0.3.7/go.mod"
	"golang.org/x/text v0.4.0"
	"golang.org/x/text v0.4.0/go.mod"
	"golang.org/x/tools v0.0.0-20180917221912-90fa682c2a6e/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/maaslalani/confetty/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"
S="${WORKDIR}/confetty-${COMMIT}"

LICENSE="MIT"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.18
"

src_compile() {
	ego build -o confetty
}

src_install() {
	dobin confetty
	einstalldocs
}
