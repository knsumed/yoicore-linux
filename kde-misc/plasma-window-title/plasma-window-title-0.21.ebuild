# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Plasma panel widget that shows the title of the active window"
HOMEPAGE="https://github.com/dhruv8sh/plasma6-window-title-applet"
SRC_URI="https://github.com/dhruv8sh/plasma6-window-title-applet/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/plasma6-window-title-applet-${PV}"

LICENSE="GPL-2"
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
	id=$(sed -n 's/.*"Id": *"\([^"]*\)".*/\1/p' metadata.json) || die
	[[ -n ${id} ]] || die "no plasmoid id"
	insinto /usr/share/plasma/plasmoids/${id}
	doins -r {contents,metadata.json}
	einstalldocs
}
