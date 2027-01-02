# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Rose Pine cursor theme in the hyprcursor format"
HOMEPAGE="https://github.com/ndom91/rose-pine-hyprcursor"
SRC_URI="https://github.com/ndom91/rose-pine-hyprcursor/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

src_install() {
	insinto /usr/share/icons/rose-pine-hyprcursor
	doins -r hyprcursors manifest.hl
	einstalldocs
}
