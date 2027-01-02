# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="ae0de9d555b518226627b2d10ee5df4a18073c60"

DESCRIPTION="Plasma theme in the Nord colours with Kvantum and Konsole support"
HOMEPAGE="https://github.com/HimDek/Utterly-Nord-Plasma"
SRC_URI="https://github.com/HimDek/Utterly-Nord-Plasma/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Utterly-Nord-Plasma-${COMMIT}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	kde-plasma/plasma-workspace
"

src_compile() { :; }

src_install() {
	insinto /usr/share/color-schemes
	doins UtterlyNord*.colors
	insinto /usr/share/konsole
	doins *.colorscheme
	insinto /usr/share/wallpapers/Utterly-Nord
	doins -r wallpaper/.
	local d v
	for d in "" -light -solid -light-solid; do
		v=Utterly-Nord${d}
		v=${v/-light/-Light}
		v=${v/-solid/-Solid}
		insinto /usr/share/plasma/look-and-feel/${v}
		doins -r look-and-feel${d}/.
		insinto /usr/share/Kvantum/${v}
		doins -r kvantum${d}/.
	done
	einstalldocs
}
