# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Go execution trace frontend"
HOMEPAGE="https://github.com/dominikh/gotraceui"

EGO_SUM=(
	"eliasnaur.com/font v0.0.0-20230308162249-dd43949cb42d"
	"eliasnaur.com/font v0.0.0-20230308162249-dd43949cb42d/go.mod"
	"gioui.org v0.4.1"
	"gioui.org v0.4.1/go.mod"
	"gioui.org/cpu v0.0.0-20210808092351-bfe733dd3334/go.mod"
	"gioui.org/cpu v0.0.0-20210817075930-8d6a761490d2"
	"gioui.org/cpu v0.0.0-20210817075930-8d6a761490d2/go.mod"
	"gioui.org/shader v1.0.8"
	"gioui.org/shader v1.0.8/go.mod"
	"gioui.org/x v0.4.0"
	"gioui.org/x v0.4.0/go.mod"
	"git.wow.st/gmp/jni v0.0.0-20210610011705-34026c7e22d0"
	"git.wow.st/gmp/jni v0.0.0-20210610011705-34026c7e22d0/go.mod"
	"github.com/go-text/typesetting v0.0.0-20230803102845-24e03d8b5372"
	"github.com/go-text/typesetting v0.0.0-20230803102845-24e03d8b5372/go.mod"
	"github.com/go-text/typesetting-utils v0.0.0-20230616150549-2a7df14b6a22"
	"github.com/go-text/typesetting-utils v0.0.0-20230616150549-2a7df14b6a22/go.mod"
	"github.com/godbus/dbus/v5 v5.0.6"
	"github.com/godbus/dbus/v5 v5.0.6/go.mod"
	"github.com/golang/snappy v0.0.4"
	"github.com/golang/snappy v0.0.4/go.mod"
	"github.com/yuin/goldmark v1.4.13/go.mod"
	"golang.org/x/crypto v0.0.0-20190308221718-c2843e01d9a2/go.mod"
	"golang.org/x/crypto v0.0.0-20210921155107-089bfa567519/go.mod"
	"golang.org/x/exp v0.0.0-20230905200255-921286631fa9"
	"golang.org/x/exp v0.0.0-20230905200255-921286631fa9/go.mod"
	"golang.org/x/exp/shiny v0.0.0-20220827204233-334a2380cb91"
	"golang.org/x/exp/shiny v0.0.0-20220827204233-334a2380cb91/go.mod"
	"golang.org/x/image v0.7.0"
	"golang.org/x/image v0.7.0/go.mod"
	"golang.org/x/mod v0.6.0-dev.0.20220419223038-86c51ed26bb4/go.mod"
	"golang.org/x/mod v0.8.0/go.mod"
	"golang.org/x/net v0.0.0-20190620200207-3b0461eec859/go.mod"
	"golang.org/x/net v0.0.0-20210226172049-e18ecbb05110/go.mod"
	"golang.org/x/net v0.0.0-20220722155237-a158d28d115b/go.mod"
	"golang.org/x/net v0.6.0/go.mod"
	"golang.org/x/sync v0.0.0-20190423024810-112230192c58/go.mod"
	"golang.org/x/sync v0.0.0-20220722155255-886fb9371eb4/go.mod"
	"golang.org/x/sync v0.1.0/go.mod"
	"golang.org/x/sys v0.0.0-20190215142949-d0b11bdaac8a/go.mod"
	"golang.org/x/sys v0.0.0-20201119102817-f84b799fce68/go.mod"
	"golang.org/x/sys v0.0.0-20210615035016-665e8c7367d1/go.mod"
	"golang.org/x/sys v0.0.0-20220520151302-bc2c85ada10a/go.mod"
	"golang.org/x/sys v0.0.0-20220722155257-8c9f86f7a55f/go.mod"
	"golang.org/x/sys v0.5.0/go.mod"
	"golang.org/x/sys v0.12.0"
	"golang.org/x/sys v0.12.0/go.mod"
	"golang.org/x/term v0.0.0-20201126162022-7de9c90e9dd1/go.mod"
	"golang.org/x/term v0.0.0-20210927222741-03fcf44c2211/go.mod"
	"golang.org/x/term v0.5.0/go.mod"
	"golang.org/x/text v0.3.0/go.mod"
	"golang.org/x/text v0.3.3/go.mod"
	"golang.org/x/text v0.3.7/go.mod"
	"golang.org/x/text v0.7.0/go.mod"
	"golang.org/x/text v0.9.0"
	"golang.org/x/text v0.9.0/go.mod"
	"golang.org/x/tools v0.0.0-20180917221912-90fa682c2a6e/go.mod"
	"golang.org/x/tools v0.0.0-20191119224855-298f0cb1881e/go.mod"
	"golang.org/x/tools v0.1.12/go.mod"
	"golang.org/x/tools v0.6.0/go.mod"
	"golang.org/x/xerrors v0.0.0-20190717185122-a985d3407aa7/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/dominikh/gotraceui/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="MIT"
# Dependent module licenses
LICENSE+=" BSD BSD-2 Unlicense"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/wayland
	media-libs/libglvnd
	x11-libs/libX11
	x11-libs/libXcursor
	x11-libs/libXfixes
	x11-libs/libxcb
	x11-libs/libxkbcommon[X]
"
RDEPEND="${DEPEND}"
DEPEND+="
	dev-util/vulkan-headers
"
BDEPEND="
	>=dev-lang/go-1.21
	virtual/pkgconfig
"

src_prepare() {
	default
	# Go 1.24 refuses methods on C types: functions in vk, as in gio 0.8;
	# the CPU renderer (only for GPUs without compute shaders) stays out
	chmod -R u+w "${WORKDIR}"/go-mod/gioui.org* || die
	cd "${WORKDIR}"/go-mod/gioui.org@v0.4.1 || die
	eapply "${FILESDIR}"/gio-0.4.1-go-1.24.patch
	cd ../gioui.org || die
	find cpu@* shader@* -name '*_linux_amd64.syso' -delete || die
	grep -rl 'arm64 || arm || amd64' cpu@* shader@* | xargs sed -i 's/arm64 || arm || amd64/arm64 || arm/' || die
}

src_compile() {
	mkdir -p "${S}"/bin || die
	# goindex=0: without it go keeps the build tags read before src_prepare
	GODEBUG=goindex=0 ego build -o "${S}"/bin/${PN} ./cmd/gotraceui
}

src_install() {
	dobin bin/*
	einstalldocs
}
