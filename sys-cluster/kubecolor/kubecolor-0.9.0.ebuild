# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Colours for the output of kubectl"
HOMEPAGE="https://github.com/kubecolor/kubecolor"

EGO_SUM=(
	"github.com/MakeNowJust/heredoc v1.0.0"
	"github.com/MakeNowJust/heredoc v1.0.0/go.mod"
	"github.com/aymanbagabas/go-osc52/v2 v2.0.1"
	"github.com/aymanbagabas/go-osc52/v2 v2.0.1/go.mod"
	"github.com/bahlo/generic-list-go v0.2.0"
	"github.com/bahlo/generic-list-go v0.2.0/go.mod"
	"github.com/buger/jsonparser v1.6.1"
	"github.com/buger/jsonparser v1.6.1/go.mod"
	"github.com/davecgh/go-spew v1.1.2-0.20180830191138-d8f796af33cc"
	"github.com/davecgh/go-spew v1.1.2-0.20180830191138-d8f796af33cc/go.mod"
	"github.com/frankban/quicktest v1.14.6"
	"github.com/frankban/quicktest v1.14.6/go.mod"
	"github.com/fsnotify/fsnotify v1.10.1"
	"github.com/fsnotify/fsnotify v1.10.1/go.mod"
	"github.com/go-viper/mapstructure/v2 v2.5.0"
	"github.com/go-viper/mapstructure/v2 v2.5.0/go.mod"
	"github.com/google/go-cmp v0.7.0"
	"github.com/google/go-cmp v0.7.0/go.mod"
	"github.com/gookit/assert v0.1.1"
	"github.com/gookit/assert v0.1.1/go.mod"
	"github.com/gookit/color v1.6.3"
	"github.com/gookit/color v1.6.3/go.mod"
	"github.com/hexops/gotextdiff v1.0.3"
	"github.com/hexops/gotextdiff v1.0.3/go.mod"
	"github.com/invopop/jsonschema v0.14.0"
	"github.com/invopop/jsonschema v0.14.0/go.mod"
	"github.com/kr/pretty v0.3.1"
	"github.com/kr/pretty v0.3.1/go.mod"
	"github.com/kr/text v0.2.0"
	"github.com/kr/text v0.2.0/go.mod"
	"github.com/lucasb-eyer/go-colorful v1.2.0"
	"github.com/lucasb-eyer/go-colorful v1.2.0/go.mod"
	"github.com/mattn/go-colorable v0.1.16"
	"github.com/mattn/go-colorable v0.1.16/go.mod"
	"github.com/mattn/go-isatty v0.0.24"
	"github.com/mattn/go-isatty v0.0.24/go.mod"
	"github.com/mitchellh/mapstructure v1.5.0"
	"github.com/mitchellh/mapstructure v1.5.0/go.mod"
	"github.com/muesli/termenv v0.16.0"
	"github.com/muesli/termenv v0.16.0/go.mod"
	"github.com/pb33f/ordered-map/v2 v2.3.1"
	"github.com/pb33f/ordered-map/v2 v2.3.1/go.mod"
	"github.com/pelletier/go-toml/v2 v2.4.3"
	"github.com/pelletier/go-toml/v2 v2.4.3/go.mod"
	"github.com/pmezard/go-difflib v1.0.1-0.20181226105442-5d4384ee4fb2"
	"github.com/pmezard/go-difflib v1.0.1-0.20181226105442-5d4384ee4fb2/go.mod"
	"github.com/rivo/uniseg v0.4.7"
	"github.com/rivo/uniseg v0.4.7/go.mod"
	"github.com/rogpeppe/go-internal v1.14.1"
	"github.com/rogpeppe/go-internal v1.14.1/go.mod"
	"github.com/sagikazarmark/locafero v0.12.0"
	"github.com/sagikazarmark/locafero v0.12.0/go.mod"
	"github.com/spf13/afero v1.15.0"
	"github.com/spf13/afero v1.15.0/go.mod"
	"github.com/spf13/cast v1.10.0"
	"github.com/spf13/cast v1.10.0/go.mod"
	"github.com/spf13/pflag v1.0.10"
	"github.com/spf13/pflag v1.0.10/go.mod"
	"github.com/spf13/viper v1.21.0"
	"github.com/spf13/viper v1.21.0/go.mod"
	"github.com/stretchr/testify v1.11.1"
	"github.com/stretchr/testify v1.11.1/go.mod"
	"github.com/subosito/gotenv v1.6.0"
	"github.com/subosito/gotenv v1.6.0/go.mod"
	"github.com/xo/terminfo v1.3.1"
	"github.com/xo/terminfo v1.3.1/go.mod"
	"go.yaml.in/yaml/v3 v3.0.5"
	"go.yaml.in/yaml/v3 v3.0.5/go.mod"
	"go.yaml.in/yaml/v4 v4.0.0-rc.6"
	"go.yaml.in/yaml/v4 v4.0.0-rc.6/go.mod"
	"golang.org/x/sys v0.47.0"
	"golang.org/x/sys v0.47.0/go.mod"
	"golang.org/x/text v0.40.0"
	"golang.org/x/text v0.40.0/go.mod"
	"gopkg.in/check.v1 v0.0.0-20161208181325-20d25e280405/go.mod"
	"gopkg.in/check.v1 v1.0.0-20201130134442-10cb98267c6c"
	"gopkg.in/check.v1 v1.0.0-20201130134442-10cb98267c6c/go.mod"
	"gopkg.in/yaml.v3 v3.0.1"
	"gopkg.in/yaml.v3 v3.0.1/go.mod"
	"k8s.io/apimachinery v0.37.2"
	"k8s.io/apimachinery v0.37.2/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/kubecolor/kubecolor/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="MIT"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD BSD-2 ISC"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	sys-cluster/kubectl
"
BDEPEND="
	>=dev-lang/go-1.27.2
"

src_compile() {
	ego build -o kubecolor -ldflags "-X main.Version=${PV}"
}

src_install() {
	dobin kubecolor
	einstalldocs
}
