# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools

DESCRIPTION="NetworkManager plugin for SSH tunnels"
HOMEPAGE="https://github.com/danfruehauf/NetworkManager-ssh"
SRC_URI="https://github.com/danfruehauf/NetworkManager-ssh/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/NetworkManager-ssh-${PV}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	app-crypt/libsecret
	dev-libs/glib:2
	net-libs/libnma
	net-misc/networkmanager:=
	x11-libs/gtk+:3
"
RDEPEND="${DEPEND}
	net-misc/openssh
	net-misc/sshpass
"
BDEPEND="
	dev-util/intltool
	sys-devel/gettext
	virtual/pkgconfig
"

src_prepare() {
	default
	eautoreconf
}

src_configure() {
	econf --without-libnm-glib
}
