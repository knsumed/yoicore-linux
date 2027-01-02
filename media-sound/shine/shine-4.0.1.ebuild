# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools

DESCRIPTION="A fast MP3 encoder implemented in fixed-point arithmetic"
HOMEPAGE="https://github.com/toots/shine"
SRC_URI="
	https://github.com/toots/shine/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="LGPL-2+"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	virtual/pkgconfig
"

src_prepare() {
	default
	eautoreconf
}
