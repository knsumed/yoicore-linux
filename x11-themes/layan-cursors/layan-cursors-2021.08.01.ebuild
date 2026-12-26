# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Round cursor theme that matches the Layan theme"
HOMEPAGE="https://github.com/vinceliuice/Layan-cursors"
SRC_URI="https://github.com/vinceliuice/Layan-cursors/archive/refs/tags/2021-08-01.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/Layan-cursors-2021-08-01"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

src_install() {
	insinto /usr/share/icons/Layan-cursors
	doins -r dist/{cursors,index.theme}
	insinto /usr/share/icons/Layan-border-cursors
	doins -r dist-border/{cursors,index.theme}
	insinto /usr/share/icons/Layan-white-cursors
	doins -r dist-white/{cursors,index.theme}
	einstalldocs
}
