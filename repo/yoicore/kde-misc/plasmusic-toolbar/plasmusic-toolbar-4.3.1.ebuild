# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Plasma panel widget that shows and controls the playing music"
HOMEPAGE="https://github.com/ccatterina/plasmusic-toolbar"
SRC_URI="https://github.com/ccatterina/plasmusic-toolbar/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	kde-plasma/plasma-workspace:6
"

src_prepare() {
	default
	rm -f CMakeLists.txt || die
}

src_install() {
	local id
	id=$(sed -n 's/.*"Id": *"\([^"]*\)".*/\1/p' src/metadata.json) || die
	[[ -n ${id} ]] || die "no plasmoid id"
	insinto /usr/share/plasma/plasmoids/${id}
	doins -r src/{contents,metadata.json}
	einstalldocs
}
