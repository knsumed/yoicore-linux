# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Bash line editor with syntax highlighting and suggestions"
HOMEPAGE="https://github.com/akinomyoga/ble.sh"
SRC_URI="https://github.com/akinomyoga/ble.sh/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"
S="${WORKDIR}/ble.sh-${PV}"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/bash
"

src_compile() {
	emake
}

src_install() {
	emake install INSDIR="${ED}/usr/share/blesh" INSDIR_DOC="${ED}/usr/share/doc/${PF}"
}

pkg_postinst() {
	elog "Add this line to ~/.bashrc:"
	elog "  source /usr/share/blesh/ble.sh"
}
