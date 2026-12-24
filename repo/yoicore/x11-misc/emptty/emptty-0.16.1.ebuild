# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module pam

DESCRIPTION="Text login screen for a tty, for X11 and Wayland sessions"
HOMEPAGE="https://github.com/tvrzna/emptty"

EGO_SUM=(
	"github.com/msteinert/pam/v2 v2.0.0"
	"github.com/msteinert/pam/v2 v2.0.0/go.mod"
	"golang.org/x/sys v0.6.0"
	"golang.org/x/sys v0.6.0/go.mod"
	"golang.org/x/term v0.6.0"
	"golang.org/x/term v0.6.0/go.mod"
)
go-module_set_globals

SRC_URI="
	https://github.com/tvrzna/emptty/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
	${EGO_SUM_SRC_URI}
"

LICENSE="MIT"
# Dependent module licenses
LICENSE+=" BSD-2 BSD"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	sys-libs/pam
	x11-libs/libX11
"
RDEPEND="
	${DEPEND}
	sys-apps/dbus
	x11-apps/xauth
"

src_compile() {
	ego build -o emptty -ldflags "-X github.com/tvrzna/emptty/src.buildVersion=v${PV}"
}

src_install() {
	dobin emptty
	doman res/emptty.1
	newpamd res/pam emptty
	newinitd res/openrc-service emptty
	insinto /etc/emptty
	newins res/conf conf
	exeinto /etc/emptty
	doexe res/motd-gen.sh
	einstalldocs
}

pkg_postinst() {
	elog "To use it as the login screen: rc-update add emptty default"
	elog "and remove the other login screen from the default runlevel."
}
