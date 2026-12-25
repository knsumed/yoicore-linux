# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

COMMIT="e190baf618ed95ee217d2fd45589bd309b37672b"

DESCRIPTION="Cursor theme in the style of macOS Big Sur"
HOMEPAGE="https://github.com/vinceliuice/WhiteSur-cursors"
SRC_URI="https://github.com/vinceliuice/WhiteSur-cursors/archive/${COMMIT}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/WhiteSur-cursors-${COMMIT}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

src_install() {
	insinto /usr/share/icons/WhiteSur-cursors
	doins -r dist/{cursors,index.theme}
	einstalldocs
}
