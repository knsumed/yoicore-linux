# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="KWin effect that animates windows moved or resized by scripts"
HOMEPAGE="https://github.com/peterfajdiga/kwin4_effect_geometry_change"
SRC_URI="https://github.com/peterfajdiga/kwin4_effect_geometry_change/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/kwin4_effect_geometry_change-${PV}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	kde-plasma/kwin:6
"

src_compile() { :; }

src_install() {
	insinto /usr/share/kwin/effects/kwin4_effect_geometry_change
	doins -r package/{contents,metadata.json}
	einstalldocs
}
