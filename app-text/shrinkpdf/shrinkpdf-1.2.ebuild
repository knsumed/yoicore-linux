# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Reduce the size of PDF files with Ghostscript"
HOMEPAGE="https://github.com/aklomp/shrinkpdf"
SRC_URI="https://github.com/aklomp/shrinkpdf/archive/refs/tags/v${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-text/ghostscript-gpl
"

src_install() {
	newbin shrinkpdf.sh shrinkpdf
	einstalldocs
}
