# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Tool for glamorous shell scripts"
HOMEPAGE="https://github.com/charmbracelet/gum"

EGO_SUM=(
	"charm.land/bubbles/v2 v2.1.1"
	"charm.land/bubbles/v2 v2.1.1/go.mod"
	"charm.land/bubbletea/v2 v2.0.10"
	"charm.land/bubbletea/v2 v2.0.10/go.mod"
	"charm.land/glamour/v2 v2.0.1"
	"charm.land/glamour/v2 v2.0.1/go.mod"
	"charm.land/lipgloss/v2 v2.0.5"
	"charm.land/lipgloss/v2 v2.0.5/go.mod"
	"charm.land/log/v2 v2.0.0"
	"charm.land/log/v2 v2.0.0/go.mod"
	"github.com/Masterminds/semver/v3 v3.5.0"
	"github.com/Masterminds/semver/v3 v3.5.0/go.mod"
	"github.com/alecthomas/chroma/v2 v2.20.0"
	"github.com/alecthomas/chroma/v2 v2.20.0/go.mod"
	"github.com/alecthomas/kong v1.15.0"
	"github.com/alecthomas/kong v1.15.0/go.mod"
	"github.com/alecthomas/mango-kong v0.1.0"
	"github.com/alecthomas/mango-kong v0.1.0/go.mod"
	"github.com/atotto/clipboard v0.1.4"
	"github.com/atotto/clipboard v0.1.4/go.mod"
	"github.com/aymerick/douceur v0.2.0"
	"github.com/aymerick/douceur v0.2.0/go.mod"
	"github.com/charmbracelet/colorprofile v0.4.3"
	"github.com/charmbracelet/colorprofile v0.4.3/go.mod"
	"github.com/charmbracelet/ultraviolet v0.0.0-20260703014108-f5a850f9c2b7"
	"github.com/charmbracelet/ultraviolet v0.0.0-20260703014108-f5a850f9c2b7/go.mod"
	"github.com/charmbracelet/x/ansi v0.11.7"
	"github.com/charmbracelet/x/ansi v0.11.7/go.mod"
	"github.com/charmbracelet/x/conpty v0.1.1"
	"github.com/charmbracelet/x/conpty v0.1.1/go.mod"
	"github.com/charmbracelet/x/editor v0.2.0"
	"github.com/charmbracelet/x/editor v0.2.0/go.mod"
	"github.com/charmbracelet/x/exp/ordered v0.1.0"
	"github.com/charmbracelet/x/exp/ordered v0.1.0/go.mod"
	"github.com/charmbracelet/x/exp/slice v0.0.0-20250327172914-2fdc97757edf"
	"github.com/charmbracelet/x/exp/slice v0.0.0-20250327172914-2fdc97757edf/go.mod"
	"github.com/charmbracelet/x/term v0.2.2"
	"github.com/charmbracelet/x/term v0.2.2/go.mod"
	"github.com/charmbracelet/x/termios v0.1.1"
	"github.com/charmbracelet/x/termios v0.1.1/go.mod"
	"github.com/charmbracelet/x/windows v0.2.2"
	"github.com/charmbracelet/x/windows v0.2.2/go.mod"
	"github.com/charmbracelet/x/xpty v0.1.3"
	"github.com/charmbracelet/x/xpty v0.1.3/go.mod"
	"github.com/clipperhouse/displaywidth v0.11.0"
	"github.com/clipperhouse/displaywidth v0.11.0/go.mod"
	"github.com/clipperhouse/uax29/v2 v2.7.0"
	"github.com/clipperhouse/uax29/v2 v2.7.0/go.mod"
	"github.com/creack/pty v1.1.24"
	"github.com/creack/pty v1.1.24/go.mod"
	"github.com/dlclark/regexp2 v1.11.5"
	"github.com/dlclark/regexp2 v1.11.5/go.mod"
	"github.com/dustin/go-humanize v1.0.1"
	"github.com/dustin/go-humanize v1.0.1/go.mod"
	"github.com/go-logfmt/logfmt v0.6.1"
	"github.com/go-logfmt/logfmt v0.6.1/go.mod"
	"github.com/gorilla/css v1.0.1"
	"github.com/gorilla/css v1.0.1/go.mod"
	"github.com/lucasb-eyer/go-colorful v1.4.0"
	"github.com/lucasb-eyer/go-colorful v1.4.0/go.mod"
	"github.com/mattn/go-runewidth v0.0.24"
	"github.com/mattn/go-runewidth v0.0.24/go.mod"
	"github.com/microcosm-cc/bluemonday v1.0.27"
	"github.com/microcosm-cc/bluemonday v1.0.27/go.mod"
	"github.com/muesli/cancelreader v0.2.2"
	"github.com/muesli/cancelreader v0.2.2/go.mod"
	"github.com/muesli/mango v0.2.0"
	"github.com/muesli/mango v0.2.0/go.mod"
	"github.com/muesli/roff v0.1.0"
	"github.com/muesli/roff v0.1.0/go.mod"
	"github.com/rivo/uniseg v0.4.7"
	"github.com/rivo/uniseg v0.4.7/go.mod"
	"github.com/sahilm/fuzzy v0.1.3"
	"github.com/sahilm/fuzzy v0.1.3/go.mod"
	"github.com/xo/terminfo v0.0.0-20220910002029-abceb7e1c41e"
	"github.com/xo/terminfo v0.0.0-20220910002029-abceb7e1c41e/go.mod"
	"github.com/yuin/goldmark v1.7.17"
	"github.com/yuin/goldmark v1.7.17/go.mod"
	"github.com/yuin/goldmark-emoji v1.0.6"
	"github.com/yuin/goldmark-emoji v1.0.6/go.mod"
	"golang.org/x/net v0.40.0"
	"golang.org/x/net v0.40.0/go.mod"
	"golang.org/x/sync v0.21.0"
	"golang.org/x/sync v0.21.0/go.mod"
	"golang.org/x/sys v0.46.0"
	"golang.org/x/sys v0.46.0/go.mod"
	"golang.org/x/text v0.39.0"
	"golang.org/x/text v0.39.0/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/charmbracelet/gum/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="MIT"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD BSD-2 ISC MIT MPL-2.0"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.26.7
"

src_compile() {
	mkdir bin || die
	ego build -o bin/ -ldflags "-X main.Version=${PV}" .
}

src_install() {
	dobin bin/*
	einstalldocs
}
