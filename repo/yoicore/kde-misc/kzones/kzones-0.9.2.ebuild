# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Snap windows into zones in KWin"
HOMEPAGE="https://github.com/gerritdevriese/kzones"
SRC_URI="https://github.com/gerritdevriese/kzones/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	kde-plasma/kwin:6
"

src_compile() { :; }

src_install() {
	insinto /usr/share/kwin/scripts/kzones
	doins -r src/{contents,metadata.json}
	einstalldocs
}
