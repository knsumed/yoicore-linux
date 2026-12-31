# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Terminal interface for the Jujutsu version control system"
HOMEPAGE="https://github.com/idursun/jjui"

EGO_SUM=(
	"charm.land/bubbles/v2 v2.2.1"
	"charm.land/bubbles/v2 v2.2.1/go.mod"
	"charm.land/bubbletea/v2 v2.1.1"
	"charm.land/bubbletea/v2 v2.1.1/go.mod"
	"charm.land/lipgloss/v2 v2.0.6"
	"charm.land/lipgloss/v2 v2.0.6/go.mod"
	"github.com/BurntSushi/toml v1.6.0"
	"github.com/BurntSushi/toml v1.6.0/go.mod"
	"github.com/MakeNowJust/heredoc v1.0.0"
	"github.com/MakeNowJust/heredoc v1.0.0/go.mod"
	"github.com/alecthomas/assert/v2 v2.11.0"
	"github.com/alecthomas/assert/v2 v2.11.0/go.mod"
	"github.com/alecthomas/chroma/v2 v2.27.0"
	"github.com/alecthomas/chroma/v2 v2.27.0/go.mod"
	"github.com/alecthomas/repr v0.5.2"
	"github.com/alecthomas/repr v0.5.2/go.mod"
	"github.com/atotto/clipboard v0.1.4"
	"github.com/atotto/clipboard v0.1.4/go.mod"
	"github.com/aymanbagabas/go-udiff v0.4.1"
	"github.com/aymanbagabas/go-udiff v0.4.1/go.mod"
	"github.com/charmbracelet/colorprofile v0.4.3"
	"github.com/charmbracelet/colorprofile v0.4.3/go.mod"
	"github.com/charmbracelet/ultraviolet v0.0.0-20261023060817-a45b7c86333f"
	"github.com/charmbracelet/ultraviolet v0.0.0-20261023060817-a45b7c86333f/go.mod"
	"github.com/charmbracelet/x/ansi v0.11.9"
	"github.com/charmbracelet/x/ansi v0.11.9/go.mod"
	"github.com/charmbracelet/x/exp/golden v0.0.0-20250806222409-83e3a29d542f"
	"github.com/charmbracelet/x/exp/golden v0.0.0-20250806222409-83e3a29d542f/go.mod"
	"github.com/charmbracelet/x/term v0.2.2"
	"github.com/charmbracelet/x/term v0.2.2/go.mod"
	"github.com/charmbracelet/x/termios v0.1.1"
	"github.com/charmbracelet/x/termios v0.1.1/go.mod"
	"github.com/charmbracelet/x/windows v0.2.2"
	"github.com/charmbracelet/x/windows v0.2.2/go.mod"
	"github.com/clipperhouse/displaywidth v0.11.0"
	"github.com/clipperhouse/displaywidth v0.11.0/go.mod"
	"github.com/clipperhouse/uax29/v2 v2.7.0"
	"github.com/clipperhouse/uax29/v2 v2.7.0/go.mod"
	"github.com/dlclark/regexp2/v2 v2.12.0"
	"github.com/dlclark/regexp2/v2 v2.12.0/go.mod"
	"github.com/google/go-cmp v0.6.0"
	"github.com/google/go-cmp v0.6.0/go.mod"
	"github.com/hexops/gotextdiff v1.0.3"
	"github.com/hexops/gotextdiff v1.0.3/go.mod"
	"github.com/kylelemons/godebug v1.1.0"
	"github.com/kylelemons/godebug v1.1.0/go.mod"
	"github.com/lucasb-eyer/go-colorful v1.4.1"
	"github.com/lucasb-eyer/go-colorful v1.4.1/go.mod"
	"github.com/mattn/go-runewidth v0.0.31"
	"github.com/mattn/go-runewidth v0.0.31/go.mod"
	"github.com/mattn/go-shellwords v1.0.16"
	"github.com/mattn/go-shellwords v1.0.16/go.mod"
	"github.com/muesli/cancelreader v0.2.2"
	"github.com/muesli/cancelreader v0.2.2/go.mod"
	"github.com/rivo/uniseg v0.4.7"
	"github.com/rivo/uniseg v0.4.7/go.mod"
	"github.com/sahilm/fuzzy v0.1.3"
	"github.com/sahilm/fuzzy v0.1.3/go.mod"
	"github.com/stretchr/testify v1.12.1"
	"github.com/stretchr/testify v1.12.1/go.mod"
	"github.com/tailscale/peercred v0.0.0-20250107143737-35a0c7bd7edc"
	"github.com/tailscale/peercred v0.0.0-20250107143737-35a0c7bd7edc/go.mod"
	"github.com/xo/terminfo v1.3.0"
	"github.com/xo/terminfo v1.3.0/go.mod"
	"github.com/yuin/gopher-lua v1.1.2"
	"github.com/yuin/gopher-lua v1.1.2/go.mod"
	"go.yaml.in/yaml/v3 v3.0.6"
	"go.yaml.in/yaml/v3 v3.0.6/go.mod"
	"golang.org/x/crypto v0.54.0"
	"golang.org/x/crypto v0.54.0/go.mod"
	"golang.org/x/mod v0.42.0"
	"golang.org/x/mod v0.42.0/go.mod"
	"golang.org/x/sync v0.24.0"
	"golang.org/x/sync v0.24.0/go.mod"
	"golang.org/x/sys v0.49.0"
	"golang.org/x/sys v0.49.0/go.mod"
	"golang.org/x/term v0.45.0"
	"golang.org/x/term v0.45.0/go.mod"
	"golang.org/x/tools v0.52.0"
	"golang.org/x/tools v0.52.0/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/idursun/jjui/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="MIT"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD OFL-1.1"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-vcs/jujutsu
"
BDEPEND="
	>=dev-lang/go-1.27.0
"

src_compile() {
	ego build -o bin/genactions ./cmd/genactions
	ego build -o bin/jjui ./cmd/jjui
}

src_install() {
	dobin bin/*
	einstalldocs
}
