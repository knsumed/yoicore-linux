# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit autotools

DESCRIPTION="ALSA compressed device interface"
HOMEPAGE="https://github.com/alsa-project/tinycompress"
SRC_URI="
	https://github.com/alsa-project/tinycompress/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

BDEPEND="
	virtual/pkgconfig
"

src_prepare() {
	default
	eautoreconf
}
