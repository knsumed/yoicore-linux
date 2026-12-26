# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson

DESCRIPTION="A fast and lightweight GIF encoding library"
HOMEPAGE="https://github.com/dloebl/cgif"
SRC_URI="
	https://github.com/dloebl/cgif/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"

src_configure() {
	local emesonargs=(
		-Dexamples=false
		-Dtests=false
	)
	meson_src_configure
}
