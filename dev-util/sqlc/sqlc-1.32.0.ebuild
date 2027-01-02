# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Generate type-safe code from SQL"
HOMEPAGE="https://github.com/sqlc-dev/sqlc"

EGO_SUM=(
	"cel.dev/cel-go v0.33.4"
	"cel.dev/cel-go v0.33.4/go.mod"
	"cel.dev/expr v0.26.0"
	"cel.dev/expr v0.26.0/go.mod"
	"filippo.io/edwards25519 v1.2.0"
	"filippo.io/edwards25519 v1.2.0/go.mod"
	"github.com/antlr4-go/antlr/v4 v4.13.1"
	"github.com/antlr4-go/antlr/v4 v4.13.1/go.mod"
	"github.com/cubicdaiya/gonp v1.0.4"
	"github.com/cubicdaiya/gonp v1.0.4/go.mod"
	"github.com/davecgh/go-spew v1.1.1"
	"github.com/davecgh/go-spew v1.1.1/go.mod"
	"github.com/fatih/structtag v1.2.0"
	"github.com/fatih/structtag v1.2.0/go.mod"
	"github.com/go-sql-driver/mysql v1.11.0"
	"github.com/go-sql-driver/mysql v1.11.0/go.mod"
	"github.com/jackc/pgpassfile v1.0.0"
	"github.com/jackc/pgpassfile v1.0.0/go.mod"
	"github.com/jackc/pgservicefile v0.0.0-20240606120523-5a60cdf6a761"
	"github.com/jackc/pgservicefile v0.0.0-20240606120523-5a60cdf6a761/go.mod"
	"github.com/jackc/pgx/v5 v5.13.0"
	"github.com/jackc/pgx/v5 v5.13.0/go.mod"
	"github.com/jackc/puddle/v2 v2.2.4"
	"github.com/jackc/puddle/v2 v2.2.4/go.mod"
	"github.com/jinzhu/inflection v1.0.0"
	"github.com/jinzhu/inflection v1.0.0/go.mod"
	"github.com/ncruces/go-sqlite3 v0.39.0"
	"github.com/ncruces/go-sqlite3 v0.39.0/go.mod"
	"github.com/ncruces/go-sqlite3-wasm/v6 v6.8.35500"
	"github.com/ncruces/go-sqlite3-wasm/v6 v6.8.35500/go.mod"
	"github.com/ncruces/julianday v1.0.0"
	"github.com/ncruces/julianday v1.0.0/go.mod"
	"github.com/riza-io/grpc-go v0.2.0"
	"github.com/riza-io/grpc-go v0.2.0/go.mod"
	"github.com/spf13/cobra v1.10.2"
	"github.com/spf13/cobra v1.10.2/go.mod"
	"github.com/spf13/pflag v1.1.0"
	"github.com/spf13/pflag v1.1.0/go.mod"
	"github.com/sqlc-dev/darkwing v0.3.0"
	"github.com/sqlc-dev/darkwing v0.3.0/go.mod"
	"github.com/sqlc-dev/doubleclick v1.1.0"
	"github.com/sqlc-dev/doubleclick v1.1.0/go.mod"
	"github.com/sqlc-dev/marino v0.4.0"
	"github.com/sqlc-dev/marino v0.4.0/go.mod"
	"github.com/sqlc-dev/meyer v0.1.3"
	"github.com/sqlc-dev/meyer v0.1.3/go.mod"
	"github.com/sqlc-dev/oliphant v0.2.1"
	"github.com/sqlc-dev/oliphant v0.2.1/go.mod"
	"github.com/sqlc-dev/teesql v1.2.0"
	"github.com/sqlc-dev/teesql v1.2.0/go.mod"
	"github.com/sqlc-dev/zetajones v0.3.0"
	"github.com/sqlc-dev/zetajones v0.3.0/go.mod"
	"github.com/tetratelabs/wazero v1.12.0"
	"github.com/tetratelabs/wazero v1.12.0/go.mod"
	"go.yaml.in/yaml/v3 v3.0.6"
	"go.yaml.in/yaml/v3 v3.0.6/go.mod"
	"golang.org/x/exp v0.0.0-20261206190424-7640f1e0f9bf"
	"golang.org/x/exp v0.0.0-20261206190424-7640f1e0f9bf/go.mod"
	"golang.org/x/net v0.64.0"
	"golang.org/x/net v0.64.0/go.mod"
	"golang.org/x/sync v0.25.0"
	"golang.org/x/sync v0.25.0/go.mod"
	"golang.org/x/sys v0.51.0"
	"golang.org/x/sys v0.51.0/go.mod"
	"golang.org/x/text v0.44.0"
	"golang.org/x/text v0.44.0/go.mod"
	"google.golang.org/genproto/googleapis/api v0.0.0-20261208174415-ec42e8b014cb"
	"google.golang.org/genproto/googleapis/api v0.0.0-20261208174415-ec42e8b014cb/go.mod"
	"google.golang.org/genproto/googleapis/rpc v0.0.0-20261208174415-ec42e8b014cb"
	"google.golang.org/genproto/googleapis/rpc v0.0.0-20261208174415-ec42e8b014cb/go.mod"
	"google.golang.org/grpc v1.86.0"
	"google.golang.org/grpc v1.86.0/go.mod"
	"google.golang.org/protobuf v1.36.12"
	"google.golang.org/protobuf v1.36.12/go.mod"
	"gopkg.in/yaml.v3 v3.0.1"
	"gopkg.in/yaml.v3 v3.0.1/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/sqlc-dev/sqlc/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="MIT"
# Dependent module licenses
LICENSE+=" Apache-2.0 BSD BSD-2 ISC MIT MPL-2.0"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	>=dev-lang/go-1.27.0
"

src_compile() {
	mkdir bin || die
	ego build -o bin/ ./cmd/sqlc
}

src_install() {
	dobin bin/*
	einstalldocs
}
