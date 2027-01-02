# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools

DESCRIPTION="Fan control for notebooks"
HOMEPAGE="https://github.com/nbfc-linux/nbfc-linux"
SRC_URI="https://github.com/nbfc-linux/nbfc-linux/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-lang/lua:=
	dev-libs/libxml2:2=
	dev-libs/openssl:=
	net-misc/curl
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_prepare() {
	default
	# not eautoreconf: configure needs the install-sh that --install adds
	autoreconf --force --install || die
}

src_configure() {
	# the Makefile does not define the exec_prefix of the default bindir
	econf --bindir="${EPREFIX}"/usr/bin --with-init-system=openrc
}
