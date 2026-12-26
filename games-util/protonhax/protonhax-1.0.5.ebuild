# Copyright 2026 yoiCore-linux contributors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Run other programs inside a running Proton game"
HOMEPAGE="https://github.com/jcnils/protonhax"
SRC_URI="https://github.com/jcnils/protonhax/archive/refs/tags/${PV}.tar.gz -> ${P}.gh.tar.gz"

LICENSE="BSD"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	app-shells/bash
"

src_install() {
	dobin protonhax
	einstalldocs
}
