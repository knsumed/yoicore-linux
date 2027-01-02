# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Additional syntax highlighting for nano"
HOMEPAGE="https://github.com/scopatz/nanorc"
SRC_URI="https://github.com/scopatz/nanorc/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/nanorc-${PV}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-editors/nano
"

src_install() {
	insinto /usr/share/nano-syntax-highlighting
	doins *.nanorc
	einstalldocs
}
