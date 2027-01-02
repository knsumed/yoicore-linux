# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Modern diagram scripting language that turns text to diagrams"
HOMEPAGE="https://github.com/terrastruct/d2"

EGO_SUM=(
	"codeberg.org/go-pdf/fpdf v0.12.0"
	"codeberg.org/go-pdf/fpdf v0.12.0/go.mod"
	"github.com/alecthomas/chroma/v2 v2.27.0"
	"github.com/alecthomas/chroma/v2 v2.27.0/go.mod"
	"github.com/aymanbagabas/go-udiff v0.4.2"
	"github.com/aymanbagabas/go-udiff v0.4.2/go.mod"
	"github.com/coder/websocket v1.8.16"
	"github.com/coder/websocket v1.8.16/go.mod"
	"github.com/d2lang/brotli v0.2.0"
	"github.com/d2lang/brotli v0.2.0/go.mod"
	"github.com/d2lang/dagro v0.4.1"
	"github.com/d2lang/dagro v0.4.1/go.mod"
	"github.com/d2lang/elk-go v0.3.2"
	"github.com/d2lang/elk-go v0.3.2/go.mod"
	"github.com/d2lang/mathjax-go v0.1.2"
	"github.com/d2lang/mathjax-go v0.1.2/go.mod"
	"github.com/d2lang/rough-go v0.2.0"
	"github.com/d2lang/rough-go v0.2.0/go.mod"
	"github.com/d2lang/util-go v0.2.0"
	"github.com/d2lang/util-go v0.2.0/go.mod"
	"github.com/dlclark/regexp2/v2 v2.13.2"
	"github.com/dlclark/regexp2/v2 v2.13.2/go.mod"
	"github.com/ericpauley/go-quantize v0.0.0-20200331213906-ae555eb2afa4"
	"github.com/ericpauley/go-quantize v0.0.0-20200331213906-ae555eb2afa4/go.mod"
	"github.com/fsnotify/fsnotify v1.10.1"
	"github.com/fsnotify/fsnotify v1.10.1/go.mod"
	"github.com/go-text/typesetting v0.3.4"
	"github.com/go-text/typesetting v0.3.4/go.mod"
	"github.com/google/jsonschema-go v0.4.3"
	"github.com/google/jsonschema-go v0.4.3/go.mod"
	"github.com/lucasb-eyer/go-colorful v1.4.1"
	"github.com/lucasb-eyer/go-colorful v1.4.1/go.mod"
	"github.com/mazznoer/csscolorparser v0.2.0"
	"github.com/mazznoer/csscolorparser v0.2.0/go.mod"
	"github.com/modelcontextprotocol/go-sdk v1.9.1"
	"github.com/modelcontextprotocol/go-sdk v1.9.1/go.mod"
	"github.com/pkg/browser v0.0.0-20240102092130-5ac0b6a4141c"
	"github.com/pkg/browser v0.0.0-20240102092130-5ac0b6a4141c/go.mod"
	"github.com/rivo/uniseg v0.4.7"
	"github.com/rivo/uniseg v0.4.7/go.mod"
	"github.com/segmentio/asm v1.1.3"
	"github.com/segmentio/asm v1.1.3/go.mod"
	"github.com/segmentio/encoding v0.5.4"
	"github.com/segmentio/encoding v0.5.4/go.mod"
	"github.com/spf13/pflag v1.1.0"
	"github.com/spf13/pflag v1.1.0/go.mod"
	"github.com/yosida95/uritemplate/v3 v3.0.2"
	"github.com/yosida95/uritemplate/v3 v3.0.2/go.mod"
	"github.com/yuin/goldmark/v2 v2.1.17"
	"github.com/yuin/goldmark/v2 v2.1.17/go.mod"
	"go.uber.org/multierr v1.11.0"
	"go.uber.org/multierr v1.11.0/go.mod"
	"golang.org/x/exp v0.0.0-20261218190411-d2ce13eaf1d9"
	"golang.org/x/exp v0.0.0-20261218190411-d2ce13eaf1d9/go.mod"
	"golang.org/x/image v0.49.0"
	"golang.org/x/image v0.49.0/go.mod"
	"golang.org/x/net v0.65.0"
	"golang.org/x/net v0.65.0/go.mod"
	"golang.org/x/oauth2 v0.35.0"
	"golang.org/x/oauth2 v0.35.0/go.mod"
	"golang.org/x/sync v0.25.0"
	"golang.org/x/sync v0.25.0/go.mod"
	"golang.org/x/sys v0.51.0"
	"golang.org/x/sys v0.51.0/go.mod"
	"golang.org/x/term v0.49.0"
	"golang.org/x/term v0.49.0/go.mod"
	"golang.org/x/text v0.45.0"
	"golang.org/x/text v0.45.0/go.mod"
	"golang.org/x/time v0.15.0"
	"golang.org/x/time v0.15.0/go.mod"
	"golang.org/x/xerrors v0.0.0-20240903120638-7835f813f4da"
	"golang.org/x/xerrors v0.0.0-20240903120638-7835f813f4da/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/terrastruct/d2/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="MPL-2.0"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD BSD-2 ISC MIT MPL-2.0"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.27.4
"

src_compile() {
	mkdir bin || die
	ego build -o bin/ .
}

src_install() {
	dobin bin/*
	einstalldocs
}
