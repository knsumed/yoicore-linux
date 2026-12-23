# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Cursor theme based on Capitaine"
HOMEPAGE="https://github.com/vinceliuice/Vimix-cursors"
SRC_URI="https://github.com/vinceliuice/Vimix-cursors/archive/refs/tags/2020-02-24.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Vimix-cursors-2020-02-24"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

src_install() {
	insinto /usr/share/icons/Vimix-cursors
	doins -r dist/.
	insinto /usr/share/icons/Vimix-white-cursors
	doins -r dist-white/.
	einstalldocs
}
