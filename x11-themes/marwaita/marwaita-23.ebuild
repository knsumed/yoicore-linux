# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="GTK theme that keeps the character of Adwaita"
HOMEPAGE="https://github.com/darkomarko42/Marwaita"
SRC_URI="https://github.com/darkomarko42/Marwaita/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Marwaita-${PV}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	x11-themes/gtk-engines-murrine
"

src_install() {
	insinto /usr/share/themes
	doins -r Marwaita*
	einstalldocs
}
