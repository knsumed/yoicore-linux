# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools

DESCRIPTION="PolicyKit agent for Xfce"
HOMEPAGE="https://github.com/ncopa/xfce-polkit"
SRC_URI="https://github.com/ncopa/xfce-polkit/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	sys-auth/polkit
	x11-libs/gtk+:3
	xfce-base/libxfce4ui:=
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_prepare() {
	default
	eautoreconf
}
