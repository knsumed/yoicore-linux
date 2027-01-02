# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit xdg

DESCRIPTION="Kora SVG icon theme"
HOMEPAGE="https://github.com/bikass/kora"
SRC_URI="
	https://github.com/bikass/kora/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz
"
S="${WORKDIR}/kora-${PV}"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	x11-themes/hicolor-icon-theme
"

src_install() {
	insinto /usr/share/icons
	doins -r kora kora-pgrey
	einstalldocs
}
