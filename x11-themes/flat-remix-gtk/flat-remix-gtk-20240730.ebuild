# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Material Design theme for GTK"
HOMEPAGE="https://github.com/daniruiz/flat-remix-gtk"
SRC_URI="https://github.com/daniruiz/flat-remix-gtk/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

src_compile() { :; }

src_install() {
	insinto /usr/share/themes
	doins -r themes/.
	einstalldocs
}
