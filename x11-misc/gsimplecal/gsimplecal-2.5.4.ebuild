# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools xdg

DESCRIPTION="Simple and lightweight GTK calendar"
HOMEPAGE="https://dmedvinsky.github.io/gsimplecal"
SRC_URI="
	https://github.com/dmedvinsky/gsimplecal/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

DEPEND="
	dev-libs/glib:2
	x11-libs/gtk+:3
"
RDEPEND="${DEPEND}"
BDEPEND="
	virtual/pkgconfig
"

src_prepare() {
	default
	eautoreconf
}
